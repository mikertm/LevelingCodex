-- The on-screen guide, navigation and opt-in recorder.
local _, ns = ...
local Q, A, C = ns.quests, ns.art, ns.C
local try = Q.try
local viewer, arrow, header, headerArt, title, arrowText, arrowArt, flatBackground, levels, arrowFile
local arrowBearing, arrowCaption, arrowFacing
local dismissed, painting, theme
local nextButton, suggestionButton, runButton, bar
local lastRow, quiet -- the step shown last; quiet = the player moved it (no completion sound)
local announced = {} -- dungeon runs whose "find a group" note was said this session
local itemButton, itemPending, updateItemButton -- itemButton false = the client can't make one
local recorder, objectiveCounts, onTaxi, flightPaths, flightTarget
local events = CreateFrame("Frame")
local ARROW_TEXTURE = "Interface\\AddOns\\LevelingCodex\\media\\quest-arrow.tga"
local BAR_TEXTURE = "Interface\\TargetingFrame\\UI-StatusBar"
local BAR_TRACK = 282 -- the bar's track width (the percent sits to its right)
local RING_TEXTURE = "Interface\\TaxiFrame\\UI-Taxi-Icon-Highlight"
local ringArt -- the ring file exists (else the arrival shows the icon alone)
local COMPASS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }

-- The arrow's tint by how far off course you face (0 to pi): green within 20 degrees of the step,
-- blending to the art's own gold (no tint) with the step 90 degrees to your side, then to red
-- from 160 degrees (behind you). db.noArrowColor keeps the gold.
local ON_COURSE, BEHIND = { 0.35, 1, 0.35 }, { 1, 0.3, 0.25 }
local function courseTint(off)
  local deg = math.deg(off)
  local c, t
  if deg <= 90 then c, t = ON_COURSE, 1 - math.max(0, math.min(1, (deg - 20) / 70))
  else c, t = BEHIND, math.max(0, math.min(1, (deg - 90) / 70)) end
  return 1 + (c[1] - 1) * t, 1 + (c[2] - 1) * t, 1 + (c[3] - 1) * t
end

-- The spot the arrow points at, aimed again from your position 20 times a second (the step itself
-- is chosen four times a second by the ticker), so the arrow turns smoothly as you strafe past.
local aim, aimAt = nil, 0
local AIM_EVERY = 0.05
local function aimAgain()
  local now = GetTime()
  if not aim or now - aimAt < AIM_EVERY then return end
  aimAt = now
  local map, x, y = Q.position()
  local bearing = Q.vector(aim, map, x, y)
  if not bearing and aim.map ~= map then bearing = Q.worldVector(aim, map, x, y) end
  if bearing and bearing ~= arrowBearing then arrowBearing, arrowFacing = bearing, false end
end

local function turnArrow()
  if not arrowBearing then return end
  aimAgain()
  local facing = try(GetPlayerFacing)
  if facing == arrowFacing then return end
  arrowFacing = facing
  -- The bearing increases clockwise. Facing and texture rotation increase counterclockwise.
  local turn = type(facing) == "number" and -arrowBearing - facing
  local rotated = turn and arrowFile ~= nil
    and type(arrowArt.SetRotation) == "function" and pcall(arrowArt.SetRotation, arrowArt, turn)
  arrowArt:SetShown(rotated)
  if rotated then
    if ns.db().noArrowColor then arrowArt:SetVertexColor(1, 1, 1)
    else arrowArt:SetVertexColor(courseTint(math.abs((turn + math.pi) % (2 * math.pi) - math.pi))) end
  end
  local compass = COMPASS[(math.floor(arrowBearing / (math.pi / 4) + 0.5) % 8) + 1]
  arrowText:SetText(rotated and arrowCaption or (compass .. (arrowCaption ~= "" and " - " .. arrowCaption or "")))
end

-- The arrival icon's bob, placed from the clock every frame (the arrow's OnUpdate): a cosine
-- 8 px high, 0.8 s a loop, so it has no seam. A Translation looping BOUNCE jumped in game where
-- it turned. bobStart = when this arrival began (nil = no icon); db.noArrowBounce keeps it still.
local BOB_HEIGHT, BOB_PERIOD = 8, 0.8
local bobStart, bobY
local function bob()
  if not bobStart then return end
  local y = 0
  if not ns.db().noArrowBounce then
    local phase = ((GetTime() - bobStart) / BOB_PERIOD) % 1
    y = BOB_HEIGHT * (1 - math.cos(2 * math.pi * phase)) / 2
  end
  if y ~= bobY then
    bobY = y
    arrow.here:SetPoint("CENTER", 0, y)
  end
end

-- A saved position wins; without one the window sits beside external quest tracker (built some
-- seconds after login, so the refresh and the ticker both check) or in its default spot. It
-- only re-anchors when the answer changes. On the tracker's right it keeps 58 px clear: the
-- item and target buttons hang up to 46 px off the window's left edge.
local placedBy, refused -- refused: a tracker the client wouldn't let us anchor to (not retried)
local PLACED = { saved = "saved position", left = "beside external quest tracker", right = "beside external quest tracker",
  default = "default spot" }

local function place()
  local p = ns.db().questPosition
  local tracker, side
  if not p then tracker, side = ns.questSupport.trackerSide() end
  if tracker and tracker == refused then tracker, side = nil, nil end
  local key = (p and "saved") or side or "default"
  if key == placedBy then return end
  -- A placed window stays put in combat: the secure buttons beside it can't follow until after.
  if placedBy and try(InCombatLockdown) then return end
  viewer:ClearAllPoints()
  local ok = true
  if p then viewer:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  elseif side == "left" then ok = pcall(viewer.SetPoint, viewer, "TOPRIGHT", tracker, "TOPLEFT", -12, -40)
  elseif side == "right" then ok = pcall(viewer.SetPoint, viewer, "TOPLEFT", tracker, "TOPRIGHT", 58, -40) end
  if not ok then refused, key = tracker, "default" end
  if key == "default" then
    viewer:ClearAllPoints()
    viewer:SetPoint("RIGHT", UIParent, "RIGHT", -48, 80)
  end
  placedBy = key
end

function ns.questViewerPlacement() return PLACED[placedBy or "default"] end

-- Forgets a dragged spot: the window goes back beside the quest tracker or to its default spot
-- (in combat it moves once combat ends, with the secure buttons beside it).
function ns.resetQuestViewerPosition()
  ns.db().questPosition = nil
  if not viewer then return end
  place()
  if placedBy ~= "saved" and updateItemButton then updateItemButton() end
end

local function font(parent, y, width, template)
  local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlightSmall")
  fs:SetPoint("TOPLEFT", 16, -y)
  fs:SetWidth(width)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(true)
  return fs
end

function ns.moveQuestStep(back, skipBoss)
  if not Q.guideEnabled() then return end
  if back then Q.back() else Q.next(skipBoss) end
  quiet = true
  ns.questRefresh()
end

-- The banner shows the guide's short name (the part before a colon; the Quests tab has the full
-- title). The dialog header art's plate is about 45% of the texture's width, so the art widens
-- with the name, Morpheus (the external UI font in its theme) drops to 12 for long names, and anything
-- longer still is cut off.
local PLATE = 0.45
local function fitHeader(text)
  text = Q.plain(text)
  if headerArt and headerArt.holder then
    -- The brass plate keeps its size, so the name gets the plate's width and only its letters shrink.
    -- Never a width taken from the text: a font that measures 0 left the plate empty.
    local room = 236
    try(header.SetWidth, header, room)
    for _, size in ipairs({ 15, 13, 11 }) do
      header.codexHead = size
      try(header.SetFont, header, A.font(header.codexFace) or ns.headFont(), size, "")
      header:SetText(text)
      local measure = header.GetUnboundedStringWidth or header.GetStringWidth
      local wide = tonumber((try(measure, header))) or 0
      A.report["title plate"] = ("size %d, text %d of %d px"):format(size, wide, room) -- /codex debug
      if wide <= room - 4 then break end
    end
    return
  end
  header:SetText(text)
  header.codexHead = 14
  try(header.SetFont, header, ns.headFont(), 14, "")
  try(header.SetWidth, header, 0)
  local width = tonumber(try(header.GetStringWidth, header)) or 0
  if width > 150 then
    header.codexHead = 12
    try(header.SetFont, header, ns.headFont(), 12, "")
    width = tonumber(try(header.GetStringWidth, header)) or width
  end
  local fits = math.min(width, 190)
  try(header.SetWidth, header, fits + 4)
  if headerArt and headerArt:IsShown() then
    headerArt:SetWidth(math.max(300, (fits + 44) / PLATE))
  end
end

-- Window comfort: its size (Settings, the setup card, Ctrl+wheel over it; 50% to 150% for small
-- screens), the background's opacity, fading to 30% in combat (the mouse over it brings it back)
-- and compact mode (db.questCompact: the title row, the bar and the buttons).
local FADED, FADE_TIME = 0.3, 0.3
local inCombat, comfortPending = false, false

-- The arrow's room above the window (clamp inset) is 76 px on screen, so 76 / scale window units.
local function arrowRoom() return 76 / (tonumber(viewer and viewer:GetScale()) or 1) end

local function applyComfort()
  if not viewer then return end
  local db = ns.db()
  local scale = math.max(0.5, math.min(1.5, tonumber(db.questViewerScale) or 1))
  local old = tonumber(viewer:GetScale()) or 1
  if math.abs(scale - old) > 0.001 then
    -- In combat the secure item and target buttons beside the window can't move, so a new size
    -- waits for PLAYER_REGEN_ENABLED.
    if try(InCombatLockdown) then
      comfortPending = true
    else
      comfortPending = false
      -- a dragged window keeps its spot on screen: its offsets are in its own (scaled) units
      local p = db.questPosition
      if type(p) == "table" and tonumber(p[3]) and tonumber(p[4]) then
        p[3], p[4] = p[3] * old / scale, p[4] * old / scale
        placedBy = nil
      end
      viewer:SetScale(scale)
      if not placedBy then place() end
      if not db.questArrowPos then try(viewer.SetClampRectInsets, viewer, 0, 0, arrowRoom(), 0) end
      updateItemButton()
    end
  end
  local a = math.max(0.2, math.min(1, tonumber(db.questViewerAlpha) or 1))
  viewer.background:SetAlpha(a)
  for _, skin in pairs(viewer.codexSkins or {}) do skin:SetAlpha(a) end
  local leather = viewer.codexSkins and viewer.codexSkins.main
  if leather and leather.tile then
    leather.tile:SetAlpha(a)
    for _, t in ipairs(leather.strips or {}) do t:SetAlpha(a) end
  end
  if viewer.euiSkin then viewer.euiSkin:SetAlpha(a) end -- the external UI panel behind it
  if type(viewer.SetBackdropColor) == "function" then
    local r, g, b = ns.rgba(C.parch)
    pcall(viewer.SetBackdropColor, viewer, r, g, b, a)
    local er, eg, eb = ns.rgba(C.edge)
    pcall(viewer.SetBackdropBorderColor, viewer, er, eg, eb, a)
  end
end

local function nudge(key, step, low, high)
  local db = ns.db()
  if type(LevelingCodexDB) ~= "table" then return end
  db[key] = math.floor(math.max(low, math.min(high, (tonumber(db[key]) or 1) + step)) * 10 + 0.5) / 10
  applyComfort()
end
function ns.setQuestViewerScale(step) nudge("questViewerScale", step, 0.5, 1.5) end
function ns.setQuestViewerAlpha(step) nudge("questViewerAlpha", step, 0.2, 1) end

local function makeViewer()
  viewer = A.frame("Frame", "LevelingCodexQuestViewer", UIParent)
  viewer:SetSize(350, 182)
  viewer:SetFrameStrata("MEDIUM")
  viewer:SetMovable(true)
  viewer:SetClampedToScreen(true)
  -- Keep the arrow (70 px tall, 6 px above the window) on screen too, e.g. beside a tracker at the top.
  try(viewer.SetClampRectInsets, viewer, 0, 0, 76, 0)
  viewer:EnableMouse(true)
  viewer:RegisterForDrag("LeftButton")
  viewer:SetScript("OnDragStart", function(self)
    if ns.db().questLocked then return end
    self.dragging = true
    self:StartMoving()
  end)
  viewer:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self.dragging = nil
    self:StopMovingOrSizing()
    local point, _, relative, x, y = self:GetPoint()
    if point then ns.db().questPosition = { point, relative, x, y } end
    placedBy = nil -- the next refresh anchors the saved spot to UIParent
    updateItemButton()
  end)
  -- Closed by the player (Esc, another addon) = dismissed until they show it again. A hidden parent
  -- isn't a close: a new character's intro cinematic and Alt+Z hide UIParent, and the window must
  -- come back with it.
  viewer:HookScript("OnHide", function(self)
    local parent = self:GetParent()
    if not painting and not (parent and not parent:IsVisible()) then dismissed = true end
    if arrow then arrow:Hide() end
    updateItemButton()
  end)
  viewer:HookScript("OnShow", function()
    if not painting and not dismissed then ns.questRefresh() end
  end)
  viewer:Hide()
  -- The controller: the window takes the pad only after you call it up (Focus the step window, a key
  -- binding), and gives it back with B, the binding again or combat. Never on its own: a window that
  -- kept the pad's buttons while you played froze Forever's controller (Gamepad.lua's manual mode).
  if ns.gamepad and ns.gamepad.attach then
    ns.gamepad.attach(viewer, { manual = true, focusables = ns.gamepad.autoFocusables(viewer) })
  end
  place()
  flatBackground = viewer:CreateTexture(nil, "BACKGROUND")
  flatBackground:SetAllPoints()
  viewer.background = flatBackground
  -- In combat the window fades to 30% unless the mouse is over it; Ctrl held over it lets the wheel
  -- resize it (otherwise the wheel stays the camera's).
  try(viewer.EnableMouseWheel, viewer, false)
  viewer:HookScript("OnEnter", function(self) self.hoverFlag = true end)
  viewer:HookScript("OnLeave", function(self) self.hoverFlag = false end)
  viewer:SetScript("OnMouseWheel", function(_, delta)
    if not try(IsControlKeyDown) then return end
    ns.setQuestViewerScale((tonumber(delta) or 0) > 0 and 0.1 or -0.1)
  end)
  viewer:HookScript("OnUpdate", function(self, elapsed)
    local hovered = self.hoverFlag or (type(self.IsMouseOver) == "function" and self:IsMouseOver() == true)
    local goal = (inCombat and not ns.db().noQuestFade and not hovered) and FADED or 1
    local a = tonumber(self:GetAlpha()) or 1
    if a ~= goal then
      local move = (tonumber(elapsed) or 0) / FADE_TIME * (1 - FADED)
      self:SetAlpha(a < goal and math.min(goal, a + move) or math.max(goal, a - move))
    end
    self.portrait:SetFaded(goal < 1)
    local wheel = hovered and try(IsControlKeyDown) and true or false
    if wheel ~= self.wheelOn then
      self.wheelOn = wheel
      try(self.EnableMouseWheel, self, wheel)
    end
  end)
  -- Compact mode's switch in the top-right corner.
  viewer.compactButton = A.iconButton(viewer, A.FILES.minusUp, "-")
  local own = A.kit() and 20 or 16
  viewer.compactButton:SetSize(own, own)
  if viewer.compactButton.icon then viewer.compactButton.icon:SetSize(own, own) end
  viewer.compactButton:SetPoint("TOPRIGHT", -7, -7)
  viewer.compactButton:SetScript("OnClick", function()
    if type(LevelingCodexDB) ~= "table" then return end
    LevelingCodexDB.questCompact = not LevelingCodexDB.questCompact
    ns.questRefresh()
  end)
  headerArt, header = A.header(viewer, "Quest Guide", 284)
  try(header.SetWordWrap, header, false)
  levels = viewer:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  levels:SetPoint("TOPRIGHT", -16, -30)
  title = font(viewer, 28, 318, "GameFontNormal")
  -- The step's icon before its title (QuestMap.lua's icons).
  viewer.titleIcon = viewer:CreateTexture(nil, "OVERLAY")
  viewer.titleIcon:SetSize(16, 16)
  viewer.titleIcon:SetPoint("TOPLEFT", 16, -27)
  viewer.titleIcon:Hide()
  -- The step's kind tints the title row, with the strongest colour behind the chip.
  viewer.statusBand = viewer:CreateTexture(nil, "ARTWORK", nil, -2)
  viewer.statusBand:SetPoint("TOPRIGHT", -13, -24)
  viewer.statusRule = viewer:CreateTexture(nil, "ARTWORK", nil, -1)
  viewer.statusRule:SetPoint("BOTTOMLEFT", viewer.statusBand, "BOTTOMLEFT")
  viewer.statusRule:SetPoint("BOTTOMRIGHT", viewer.statusBand, "BOTTOMRIGHT")
  viewer.statusRule:SetHeight(1)
  viewer.chip = CreateFrame("Frame", nil, viewer)
  viewer.chip:SetSize(40, 14)
  viewer.chip.plate = viewer.chip:CreateTexture(nil, "ARTWORK")
  viewer.chip.plate:SetAllPoints()
  if A.kit() then
    viewer.chip.skin = A.newSlice(viewer.chip, "ARTWORK", 1)
    viewer.chip.skin:SetPiece("pill")
    viewer.chip.skin:Fit(viewer.chip, 0.8, 0, 2)
  end
  viewer.chip.text = viewer.chip:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  viewer.chip.text:SetPoint("CENTER", 0, 0)
  viewer.chip:Hide()
  -- The step's NPC (QuestPortrait.lua), left of the title for pickups, turn-ins and kills.
  viewer.portrait = ns.makeQuestPortrait(viewer)
  viewer.portrait:SetPoint("TOPLEFT", 12, -26)
  -- A turn-in's XP under the title: a purple chip "+N XP", then "levels you up" when it would.
  viewer.xp = CreateFrame("Frame", nil, viewer)
  viewer.xp:SetSize(60, 14)
  viewer.xp.plate = viewer.xp:CreateTexture(nil, "ARTWORK")
  viewer.xp.plate:SetAllPoints()
  viewer.xp.plate:SetColorTexture(0.23, 0.16, 0.37, 0.9)
  viewer.xp.text = viewer.xp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  viewer.xp.text:SetPoint("CENTER", 0, 0)
  viewer.xp.text:SetTextColor(0.84, 0.78, 1)
  viewer.xp.note = viewer.xp:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  viewer.xp.note:SetPoint("LEFT", viewer.xp, "RIGHT", 6, 0)
  viewer.xp.note:SetTextColor(0.84, 0.78, 1)
  viewer.xp:Hide()
  -- A step the game finishes: the window's edge glows once (gold lines inside the border, fading).
  local glow = CreateFrame("Frame", nil, viewer)
  glow:SetAllPoints()
  glow:SetAlpha(0)
  local glowEdges = {}
  viewer.glowEdge = function(c) -- gold, or the accent in the external UI theme
    for _, t in ipairs(glowEdges) do t:SetColorTexture(c[1], c[2], c[3], 0.9) end
  end
  local function edge(a, b, w, h)
    local t = glow:CreateTexture(nil, "OVERLAY")
    glowEdges[#glowEdges + 1] = t
    t:SetColorTexture(1, 0.82, 0.25, 0.9)
    try(t.SetBlendMode, t, "ADD")
    t:SetPoint(a, 4 * (a:find("LEFT") and 1 or -1), 4 * (a:find("TOP") and -1 or 1))
    t:SetPoint(b, 4 * (b:find("LEFT") and 1 or -1), 4 * (b:find("TOP") and -1 or 1))
    if w then t:SetWidth(w) else t:SetHeight(h) end
  end
  edge("TOPLEFT", "TOPRIGHT", nil, 2)
  edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
  edge("TOPLEFT", "BOTTOMLEFT", 2, nil)
  edge("TOPRIGHT", "BOTTOMRIGHT", 2, nil)
  if type(glow.CreateAnimationGroup) == "function" then
    viewer.glowAnim = glow:CreateAnimationGroup()
    local fade = viewer.glowAnim:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetDuration(0.4)
  end

  -- The button row: a wide Next step in the theme's colour between small icon buttons (Back, Quests,
  -- Hide) that name themselves on hover; the offer button above is a primary button too.
  local function icon(label, x, file, fallback, action)
    local b = A.iconButton(viewer, file, fallback)
    b:SetPoint("BOTTOMLEFT", x, 12)
    b.codexLabel, b.tipTitle = label, label
    b:SetScript("OnClick", action)
    return b
  end
  local function primary(label, x, width, action, bottom)
    local b = A.primaryButton(viewer)
    b:SetSize(width, 24)
    b:SetPoint("BOTTOMLEFT", x, bottom or 12)
    b:SetLabel(label)
    b.codexLabel = label
    b:SetScript("OnClick", action)
    return b
  end
  -- Keep controller focus in the Quests tab so the overlay can stay up during gameplay.
  viewer.buttons = {
    icon("Back", 12, A.FILES.prevUp, "<", function() ns.moveQuestStep(true) end),
    icon("Quests", 302, A.FILES.questBook, "Q", function(self, mouse)
      -- left: the routes for your level (QuestRouteMenu.lua); right: the Quests tab
      if mouse == "RightButton" or not ns.routeMenu or Q.guidanceMode() ~= "normal"
          or not ns.routeMenu.toggle(self) then
        if ns.routeMenu then ns.routeMenu.hide() end
        ns.openQuestStep()
      end
    end),
  }
  viewer.questsButton = viewer.buttons[2]
  viewer.questsButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  viewer.questsButton.tipTitle = "Quests"
  viewer.questsButton.tipText = "Click: pick a route for your level. It starts the route, or picks it up where you left it.\nRight-click: open the Quests tab."
  viewer:HookScript("OnHide", function() if ns.routeMenu then ns.routeMenu.hide() end end)
  -- Hide sits in the top-right corner beside Compact (the close art: minus is compact's).
  viewer.hideButton = icon("Hide", 0, A.FILES.closeUp, "x", ns.hideQuestViewer)
  viewer.hideButton:SetSize(own + 2, own + 2)
  if viewer.hideButton.icon then viewer.hideButton.icon:SetSize(own, own) end
  viewer.hideButton:ClearAllPoints()
  viewer.hideButton:SetPoint("TOPRIGHT", -5, -6)
  viewer.compactButton:ClearAllPoints()
  viewer.compactButton:SetPoint("RIGHT", viewer.hideButton, "LEFT", -2, 0)
  viewer.buttons[#viewer.buttons + 1] = viewer.hideButton
  runButton = icon("Dungeon", 238, "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", "D", function(_, mouse)
    local run = Q.readyRun()
    if not run then
      -- no run ready yet: open the best dungeon at your level
      local spare = viewer.spareRun
      if spare and mouse ~= "RightButton" then ns.openQuestGuide(spare) end
      return
    end
    if mouse == "RightButton" then ns.restQuestRun(run) return end
    Q.jump(run); ns.showQuestViewer()
  end)
  runButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  runButton:SetScript("OnEnter", function(self)
    ns.dungeonButtonTip(self)
    A.showTip(self)
  end)
  viewer.buttons[#viewer.buttons + 1] = runButton
  runButton:Hide()
  -- Find: the nearest repair, vendor, innkeeper, trainer... (ServiceFinder.lua); right-click = back to the step.
  local findButton = icon("Find", 270, A.FILES.findUp, "?", function(self, mouse)
    if not ns.services then return end
    if mouse == "RightButton" then ns.services.stop() return end
    ns.services.toggleMenu(self)
  end)
  findButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  findButton.glowTex = findButton:CreateTexture(nil, "BACKGROUND")
  findButton.glowTex:SetAllPoints()
  findButton.glowTex:SetColorTexture(1, 0.82, 0.25, 0.3)
  findButton.glowTex:Hide()
  viewer.buttons[#viewer.buttons + 1] = findButton
  viewer.findButton = findButton
  viewer:HookScript("OnHide", function() if ns.services then ns.services.hideMenu() end end)
  nextButton = primary("Next", 44, 222, function(_, mouse)
    local row = Q.current()
    ns.moveQuestStep(mouse == "RightButton", row and row.step.optionalBoss)
  end)
  nextButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  nextButton:SetLabel("Next step", true)
  viewer.markBoss = primary("Mark defeated", 158, 108, function() ns.moveQuestStep(false) end)
  viewer.markBoss:ClearAllPoints()
  viewer.markBoss:SetPoint("BOTTOMLEFT", nextButton, "BOTTOMRIGHT", 6, 0)
  viewer.markBoss.tipTitle = "Record a boss kill manually"
  viewer.markBoss:Hide()
  -- Boss steps: share the fight's plan and mechanics, in party chat or as a whisper to one player.
  -- Placed under the tactics by the refresh.
  viewer.shareParty = primary("Post tactics", 16, 156, function() ns.postBossTactics() end)
  viewer.shareParty.tipTitle = "Post the tactics in chat"
  viewer.shareParty.tipText = "Sends this boss's plan and mechanics to your party (raid or instance group) chat, a line each. On your own, they show only in your chat window."
  viewer.shareParty:Hide()
  viewer.shareWhisper = primary("Whisper tactics", 178, 156, function() ns.askBossWhisper() end)
  viewer.shareWhisper:SetLabel("Whisper a friend")
  viewer.shareWhisper.tipTitle = "Whisper the tactics"
  viewer.shareWhisper.tipText = "Sends them to one player only, so the party chat stays quiet. Fills in your target or the last name you used."
  viewer.shareWhisper:Hide()
  suggestionButton = primary("", 16, 318, function()
    local row = Q.current()
    if ns.partyHelping() then
      ns.partyStopHelp()
    elseif Q.skippedByYou(row) then
      Q.bringBack(row)
      quiet = true
      ns.questRefresh()
    elseif row and row.step.type == "plan" then
      ns.planQuestRun(row.step.dungeon, true)
    elseif row and row.step.type == "elite" then
      ns.chooseEliteQuest(row.step.eliteQuest, true)
    elseif Q.lookingAt() then
      Q.leaveReview()
      quiet = true
      ns.questRefresh()
    elseif Q.awayGiver(row) then -- before leaving a side guide: Mount Hyjal at 60 is one
      ns.skipAwayGiver()
    elseif Q.repSkip(row) then
      ns.skipRepLocked()
    elseif row and row.section.side then
      Q.returnToRoute()
      quiet = true
      ns.questRefresh()
    else
      local suggestion = Q.suggestions()[1]
      local related = not suggestion and Q.relatedGuide()
      if suggestion then ns.followSuggestedQuestSection(suggestion)
      elseif related then ns.openQuestGuide(related)
      elseif ns.questSetupDue() then ns.openQuestSetup() end
    end
  end, 39)

  -- The completion bar under the step's title: a thin track, the fill in the theme's accent and the
  -- percent at its end. A new value slides in over 0.5 s (ease-out); hover for the counts, click
  -- for the route.
  bar = CreateFrame("Button", "LevelingCodexQuestBar", viewer)
  bar:SetSize(318, 10)
  bar.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
  bar.edge:SetPoint("LEFT", 0, 0)
  bar.edge:SetSize(BAR_TRACK + 2, 8)
  bar.track = bar:CreateTexture(nil, "BACKGROUND")
  bar.track:SetPoint("LEFT", 1, 0)
  bar.track:SetSize(BAR_TRACK, 6)
  bar.track:SetColorTexture(0, 0, 0, 0.6)
  if A.kit() then
    -- a groove cut in the leather
    bar.skin = A.newSlice(bar, "BACKGROUND", 1)
    bar.skin:SetPiece("track")
    bar.skin:Place(bar, 0, 0, BAR_TRACK + 2, 10)
    bar.edge:SetAlpha(0); bar.track:SetAlpha(0)
  end
  bar.fill = bar:CreateTexture(nil, "ARTWORK")
  bar.fill:SetPoint("LEFT", bar.track, "LEFT", 0, 0)
  bar.fill:SetSize(0.01, 6)
  bar.fillArt = A.hasFile(BAR_TEXTURE)
  if bar.fillArt then bar.fill:SetTexture(BAR_TEXTURE) end
  bar.pct = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  bar.pct:SetPoint("RIGHT", 0, 0)
  bar.pct:SetJustifyH("RIGHT")
  bar:SetScript("OnClick", function() ns.openQuestRoute() end)
  bar:SetScript("OnEnter", function(self)
    local row = Q.current()
    if not (GameTooltip and row) then return end
    local passed, total = Q.stepProgress(row.section)
    local done, quests = Q.turninProgress(row.section)
    local pct = total > 0 and math.floor(passed * 100 / total) or 0
    local GameTooltip = ns.art.openTip(self, "ANCHOR_BOTTOM", Q.plain(row.section.title .. ": " .. passed .. " of " .. total .. " steps done (" .. pct .. "%)"))
    GameTooltip:AddLine(done .. " of " .. quests .. " quests turned in", 0.8, 0.8, 0.8)
    GameTooltip:AddLine("Click to see the route.", 1, 1, 1)
    GameTooltip:Show()
  end)
  bar:SetScript("OnLeave", function() ns.art.hideTip() end)
  bar:Hide()

  -- No box: a rotating arrow over the world with the distance under it, like the game's own pointers.
  -- It has its own spot once dragged (db.questArrowPos); until then it sits above the step window.
  -- Only the 48 px arrow takes the mouse, so the camera still turns around it, and it takes the
  -- wheel only while Ctrl is held over it (to resize it): otherwise the wheel zooms the camera.
  arrow = CreateFrame("Frame", "LevelingCodexQuestArrow", UIParent)
  arrow:SetSize(48, 48)
  arrow:SetFrameStrata("MEDIUM")
  arrow:SetMovable(true)
  arrow:SetClampedToScreen(true)
  arrow:EnableMouse(true)
  arrow:RegisterForDrag("LeftButton")
  try(arrow.EnableMouseWheel, arrow, false)
  arrow:Hide()
  arrowArt = arrow:CreateTexture(nil, "ARTWORK")
  arrowArt:SetAllPoints()
  if A.hasFile(ARROW_TEXTURE) then arrowFile = ARROW_TEXTURE; arrowArt:SetTexture(arrowFile) end
  arrowText = arrow:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  arrowText:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
  arrowText:SetWidth(380)
  arrowText:SetJustifyH("CENTER")
  arrowText:SetWordWrap(true)
  try(arrowText.SetShadowColor, arrowText, 0, 0, 0, 1)
  try(arrowText.SetShadowOffset, arrowText, 1, -1)
  -- Arrival: the step's icon bobs over a gold ring that pulses once (Settings > Animate the arrow).
  arrow.here = arrow:CreateTexture(nil, "ARTWORK")
  arrow.here:SetSize(36, 36)
  arrow.here:SetPoint("CENTER")
  -- Between whole pixels too, or the slow top and bottom of the bob step a pixel at a time.
  try(arrow.here.SetSnapToPixelGrid, arrow.here, false)
  try(arrow.here.SetTexelSnappingBias, arrow.here, 0)
  arrow.here:Hide()
  arrow.ring = arrow:CreateTexture(nil, "BACKGROUND")
  arrow.ring:SetSize(72, 72)
  arrow.ring:SetPoint("CENTER")
  arrow.ring:Hide()
  ringArt = A.hasFile(RING_TEXTURE)
  if ringArt then
    arrow.ring:SetTexture(RING_TEXTURE)
    try(arrow.ring.SetBlendMode, arrow.ring, "ADD")
    arrow.ring:SetVertexColor(1, 0.82, 0.25)
  end
  if type(arrow.ring.CreateAnimationGroup) == "function" then
    arrow.pulse = arrow.ring:CreateAnimationGroup()
    local grow = arrow.pulse:CreateAnimation("Scale")
    if type(grow.SetScaleFrom) == "function" then
      try(grow.SetScaleFrom, grow, 0.6, 0.6)
      try(grow.SetScaleTo, grow, 1.4, 1.4)
    else
      try(grow.SetScale, grow, 1.4, 1.4)
    end
    grow:SetDuration(0.6)
    local fade = arrow.pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetDuration(0.6)
    -- ends faded out (no frame back at full alpha before OnFinished hides it); arrive() resets it
    try(arrow.pulse.SetToFinalAlpha, arrow.pulse, true)
    arrow.pulse:SetScript("OnFinished", function() arrow.ring:Hide() end)
  end
  -- The wheel is the arrow's only while Ctrl is held over it.
  local wheel, said = false, nil
  arrow:SetScript("OnUpdate", function()
    -- a caption on more lines lifts the arrow, so its last line stays clear of the title plate
    local text = arrowText:GetText()
    if text ~= said then
      said = text
      local lift = math.max(0, math.floor((arrowText:GetStringHeight() or 0) - (A.kit() and 18 or 27)))
      if lift ~= (arrow.lift or 0) then
        arrow.lift = lift
        if type(ns.db().questArrowPos) ~= "table" then ns.placeQuestArrow() end
      end
    end
    local want = arrow.hovered and try(IsControlKeyDown) and true or false
    if want ~= wheel then
      wheel = want
      try(arrow.EnableMouseWheel, arrow, want)
    end
    turnArrow()
    bob()
  end)
  arrow:SetScript("OnDragStart", function(self)
    if not ns.db().questArrowLocked then self:StartMoving() end
  end)
  arrow:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    if not ns.db().questArrowLocked then ns.saveQuestArrowSpot() end
    ns.placeQuestArrow()
  end)
  arrow:SetScript("OnMouseWheel", function(_, delta)
    if not try(IsControlKeyDown) then return end
    local db = ns.db()
    -- a moved arrow grows and shrinks around its centre: keep that spot in screen units first
    if type(db.questArrowPos) == "table" then ns.saveQuestArrowSpot() end
    local scale = (tonumber(db.questArrowScale) or 1) + ((tonumber(delta) or 0) > 0 and 0.1 or -0.1)
    db.questArrowScale = math.floor(math.max(0.6, math.min(2, scale)) * 10 + 0.5) / 10
    ns.placeQuestArrow()
  end)
  arrow:SetScript("OnEnter", function(self)
    self.hovered = true
    if not GameTooltip then return end
    local GameTooltip = ns.art.openTip(self, "ANCHOR_TOP", "Quest arrow")
    GameTooltip:AddLine("Drag to move it. Ctrl+mouse wheel changes its size.", 1, 1, 1)
    GameTooltip:Show()
  end)
  arrow:SetScript("OnLeave", function(self)
    self.hovered = false
    wheel = false
    try(self.EnableMouseWheel, self, false)
    ns.art.hideTip()
  end)
  ns.placeQuestArrow()
end

-- Save where the arrow's centre is, in UIParent units (its own units times its scale), so a later
-- size change keeps that centre: { "CENTER", "BOTTOMLEFT", x, y, true }. An older save without the
-- fifth field holds the anchor and offsets as dragged, in the arrow's own units.
function ns.saveQuestArrowSpot()
  if not arrow then return end
  local x, y = arrow:GetCenter()
  local scale = tonumber(arrow:GetScale()) or 1
  if type(x) == "number" and type(y) == "number" then ns.db().questArrowPos = { "CENTER", "BOTTOMLEFT", x * scale, y * scale, true } end
end

-- The arrow's spot: the saved one (and then the step window no longer keeps room above itself for
-- it), else above the step window; its size from db.questArrowScale (60-200%).
function ns.placeQuestArrow()
  if not arrow then return end
  local db = ns.db()
  local p = db.questArrowPos
  local scale = math.max(0.6, math.min(2, tonumber(db.questArrowScale) or 1))
  arrow:ClearAllPoints()
  arrow:SetScale(scale)
  if type(p) == "table" and type(p[1]) == "string" then
    local x, y = tonumber(p[3]) or 0, tonumber(p[4]) or 0
    if p[5] then x, y = x / scale, y / scale end
    arrow:SetPoint(p[1], UIParent, type(p[2]) == "string" and p[2] or p[1], x, y)
    try(viewer.SetClampRectInsets, viewer, 0, 0, 0, 0)
  else
    arrow:SetPoint("BOTTOM", viewer, "TOP", 0, (A.kit() and 40 or 28) + (arrow.lift or 0))
    try(viewer.SetClampRectInsets, viewer, 0, 0, arrowRoom(), 0)
  end
end

-- The flight timer: where you're flying (the node TakeTaxiNode took), how long you've flown and,
-- once a flight between the same two points has been timed, about how long is left.
local flight = {}
local function clock(seconds)
  seconds = math.max(0, math.floor(seconds + 0.5))
  return math.floor(seconds / 60) .. ":" .. string.format("%02d", seconds % 60)
end

local function flightTimes()
  local db = ns.db()
  if type(db.flightTimes) ~= "table" then db.flightTimes = {} end
  return db.flightTimes
end

local function flightText()
  local now = GetTime()
  flight.start = flight.start or now
  local elapsed = now - flight.start
  local text = "In flight" .. (flight.to and (" to " .. flight.to:match("^[^,]+")) or "") .. " - " .. clock(elapsed)
  local known = flight.from and flight.to and flightTimes()[flight.from .. ">" .. flight.to]
  if type(known) == "number" and known > elapsed then text = text .. "\nabout " .. clock(known - elapsed) .. " left" end
  return text
end

-- The timed length of the flight just taken, when one between the same two points was timed.
function ns.questFlightEstimate()
  local known = flight.from and flight.to and flightTimes()[flight.from .. ">" .. flight.to]
  return type(known) == "number" and known or nil
end

-- Every tick: a landing stores the flight's time.
local function tickFlight()
  if Q.inFlight() then
    flight.start = flight.start or GetTime()
  elseif flight.start then
    if flight.from and flight.to then flightTimes()[flight.from .. ">" .. flight.to] = GetTime() - flight.start end
    if ns.stats then ns.stats.flightTime(GetTime() - flight.start) end
    -- The hub flight never sends you straight back while the step is in the zone you left (Q.hubFlight).
    Q.lastFlight = flight.from and { from = flight.from, map = flight.map } or nil
    flight = {}
  end
end

-- Arrival time: your speed over the last moments gives "120 yd - 0:24" while you move toward the spot.
local pace = {}
local function eta(yards)
  local map, x, y = Q.position()
  local now = GetTime()
  if pace.at and now - pace.at >= 0.2 then
    local moved = pace.map == map and select(2, Q.vector({ map = map, x = pace.x, y = pace.y }, map, x, y))
    local speed = moved and moved / (now - pace.at)
    if speed then pace.speed = pace.speed and (pace.speed * 0.6 + speed * 0.4) or speed end
    pace.at = nil
  end
  if not pace.at then pace.map, pace.x, pace.y, pace.at = map, x, y, now end
  if yards and pace.speed and pace.speed > 2 then return " - " .. clock(yards / pace.speed) end
  return ""
end

-- Arrival: the arrow becomes the step's icon (a gold dot when the client lacks its file), bobbing,
-- and the ring pulses once. `key` tells a new arrival (another step or path point) from the same one.
local arrivedKey
local function arrive(key, step, caption)
  arrowText:SetText(caption)
  arrowBearing, aim = nil, nil
  arrowArt:Hide()
  if arrivedKey == key then return end
  arrivedKey = key
  ns.questMap.paintIcon(arrow.here, step, 36, 12)
  arrow.here:Show()
  if arrow.pulse and ringArt then
    arrow.pulse:Stop()
    arrow.ring:SetAlpha(1)
    arrow.ring:Show()
    arrow.pulse:Play()
  end
  bobStart = bobStart or GetTime() -- one arrival straight after another bobs on without a jump
  bob()
end

local function leave()
  if not arrivedKey then return end
  arrivedKey = nil
  arrow.here:Hide()
  arrow.ring:Hide()
  bobStart, bobY = nil, nil
  arrow.here:SetPoint("CENTER", 0, 0)
  if arrow.pulse then arrow.pulse:Stop() end
end

local CORPSE = { type = "spot" }

-- As a ghost the arrow leads back to your corpse instead of the step.
local function paintCorpse(corpse, lead)
  arrow:Show()
  arrowArt:Hide()
  local map, x, y = Q.position()
  local bearing, yards = Q.vector(corpse, map, x, y)
  if not bearing then bearing, yards = Q.worldVector(corpse, map, x, y) end
  local to = corpse
  if lead and yards then
    local b = Q.vector(lead.aim, map, x, y) or Q.worldVector(lead.aim, map, x, y)
    if b and (yards > Q.arrived("corpse") or lead.yards > yards + 20) then to, bearing, yards = lead.aim, b, lead.yards end
  end
  if yards and yards <= Q.arrived("corpse") then
    arrive("corpse", CORPSE, "Your corpse is here")
    return
  end
  leave()
  if bearing then
    aim = to
    arrowBearing, arrowCaption, arrowFacing = bearing, (lead and lead.link and ns.questWalkLink(lead.link) .. "\n" or "") .. "Your corpse - " .. math.floor(yards + 0.5) .. " yd", false
    turnArrow()
  else
    arrowText:SetText("Return to your corpse")
  end
end

-- What the arrow leads to, for the minimap (QuestMap.lua): { spot, step, kind = "step" / "spawn" /
-- "leg" / "corpse", caption, key }, or nil (no step, in flight, the window hidden). Kept up to date
-- with the arrow turned off too.
local arrowGoal
function ns.questArrowGoal() return arrowGoal end

-- A side trip the arrow leads to instead of the step (a profession trainer or book vendor):
-- { map, x, y, type = "goto", npc, name, why }. Ends at that NPC (talking to anyone within reach
-- of it), a minute after arriving, or when pointed again. A farm's loop (`farm`) waits under a trip
-- made from it (`resume`: a vendor, a mailbox) and takes the arrow back when that trip ends.
local errand

function ns.questErrand() return errand end
-- Where ending the side trip leads: "farm" (its loop waits under it) or "step".
function ns.questErrandBack() return errand and errand.resume and "farm" or "step" end

-- FarmGuide.lua keeps the farm for after a /reload.
function ns.setQuestErrand(to)
  errand = to
  if ns.farmWayChanged then ns.farmWayChanged(to and (to.farm and to or to.resume) or nil) end
end

-- `quiet`: no chat line, and a closed step window stays closed (a farm picked up after a /reload).
function ns.pointArrowTo(place, why, quiet)
  if not Q.guideEnabled() then
    if place then ns.sayAs("quests", Q.plain(place.name .. (place.zone and (" in " .. place.zone) or "")
      .. string.format(" (%.1f, %.1f).", place.x, place.y))) end
    return
  end
  if errand and (not place or (place.name == errand.npc and place.map == errand.map
      and (place.x == nil or (place.x == errand.x and place.y == errand.y)))) then
    ns.setQuestErrand(errand.resume)
    ns.sayAs("quests", errand and Q.plain("the arrow leads round " .. errand.npc .. " again.") or "the arrow leads to your step again.")
    ns.questRefresh()
    return
  end
  if not place then return end
  -- `points` (a gold farm's spawn spots, AuctionFarms.lua) make a loop the arrow walks in turn:
  -- `reach` yards to pass a spot, and `stay` keeps it until pointed again (no minute after arriving).
  ns.setQuestErrand({ map = place.map, x = place.x, y = place.y, type = "goto", npc = place.name, name = place.name,
    why = why, errand = true, label = place.label, points = place.points, reach = place.reach, stay = place.stay,
    farm = place.farm, resume = not place.farm and errand and (errand.farm and errand or errand.resume) or nil })
  if quiet then ns.questRefresh(); return end
  ns.showQuestViewer()
  if viewer and viewer:IsShown() and not ns.db().noQuestArrow then
    ns.sayAs("quests", Q.plain("the arrow points to " .. place.name .. (place.hint or "") .. (place.zone and (" in " .. place.zone) or "") ..
      (why and (" (" .. why .. ")") or "") .. "." .. (place.back or " /codex way again leads back to your step.")))
  else
    ns.sayAs("quests", Q.plain(place.name .. (place.zone and (" is in " .. place.zone) or "") ..
      string.format(" at %.1f, %.1f", place.x, place.y) .. ": the arrow shows with the step window."))
  end
  ns.questRefresh()
end

local function errandDone()
  if not errand or errand.stay then return end
  local map, x, y = Q.position()
  local _, yards = Q.vector(errand, map, x, y)
  if yards and yards <= 15 then
    ns.setQuestErrand(errand.resume)
    ns.questRefresh()
  end
end
-- Opening a mailbox, the bank, the auction house, a stable or a flight map (ServiceFinder.lua).
ns.questErrandReached = function() errandDone() end

-- The walking map's line to where the arrow leads, unless you stand there already.
function ns.questWalk(goal, spot, map, x, y)
  if ns.db().noWalkMap or not Q.walkLine then return end
  return Q.walkLine(spot, map, x, y, goal.path and spot.x == goal.x and spot.y == goal.y or nil)
end
function ns.questWalkLink(link)
  if link.kind == "ask" then return link.label end
  if link.kind == "portal" then return "Take " .. (link.label:find("^The ") and "" or "the ") .. link.label end
  return "Take " .. (link.label:find("^The ") and "the " .. link.label:sub(5) or "the " .. link.label)
end

local function paintArrow()
  arrowGoal = nil
  if not viewer or not viewer:IsShown() then
    if arrow then arrow:Hide() end
    return
  end
  if errand and not errand.stay and errand.arrivedAt and GetTime() - errand.arrivedAt > 60 then ns.setQuestErrand(errand.resume) end
  local row = Q.current()
  local goal = row and row.step
  if errand then
    goal = errand
    row = { key = "errand:" .. errand.npc, step = errand }
  end
  arrowBearing, aim = nil, nil
  if Q.inInstanceMap() then
    leave()
    if arrow then arrow:Hide() end
    return
  end
  local off = ns.db().noQuestArrow
  local corpse = Q.corpse()
  if corpse then
    local map, x, y = Q.position()
    local lead = corpse.map and not ns.db().noWalkMap and Q.walkLine and Q.walkLine(corpse, map, x, y, corpse.inside) or nil
    arrowGoal = { lead = lead, spot = corpse, step = CORPSE, kind = "corpse", caption = "Your corpse", key = "corpse" }
    if off then
      leave()
      arrow:Hide()
    else
      paintCorpse(corpse, lead)
    end
    return
  end
  if not goal then
    leave()
    arrow:Hide()
    return
  end
  if Q.inFlight() then
    leave()
    if off then arrow:Hide(); return end
    arrow:Show()
    arrowArt:Hide()
    arrowText:SetText(flightText())
    return
  end
  if not goal.map or not (goal.x or goal.points) then
    leave()
    arrow:Hide()
    return
  end
  local map, x, y = Q.position()
  local spot, point, count, kind = Q.waypoint(goal)
  local step, travel = Q.destination(spot, map)
  -- two parts read better on two lines ("Take the tunnel..." / "then fly to ...")
  if travel then travel = travel:gsub(", then ", ",\nthen ", 1) end
  -- quest database's nearest spawn leads the last mile of a kill or collect step (quest trackerSupport.lua).
  local spawn, spawnName
  if step == goal then spawn, spawnName = ns.questSupport.nearest(goal, map, x, y) end
  local key = row.key .. ":" .. tostring(point or "")
  -- The walking map's line there: round what stands between, to the corner you walk to next.
  local lead = (spawn or step) and ns.questWalk(goal, spawn or step, map, x, y)
  if lead and lead.link then travel = ns.questWalkLink(lead.link) end
  if spawn or step then
    arrowGoal = { lead = lead, spot = spawn or step, step = goal, kind = spawn and "spawn" or travel and "leg" or "step",
      caption = spawnName or travel, key = spawn and (key .. ":" .. spawnName) or key }
  end
  if off then
    leave()
    arrow:Hide()
    return
  end
  arrow:Show()
  local bearing, yards = Q.vector(spawn or step, map, x, y)
  -- A flight master or flight path on the way can be across a zone border.
  if not bearing and not spawn and step and (step.leg or step.world or Q.continentMap(map)) then
    bearing, yards = Q.worldVector(step, map, x, y)
  end
  if lead and bearing and yards then
    -- a cave under your feet isn't reached yet: what counts is what's left to walk
    local b = Q.vector(lead.aim, map, x, y) or Q.worldVector(lead.aim, map, x, y)
    if b then
      if lead.yards > yards + 20 or yards > Q.arrived(spawn and "spawn" or "npc") then yards = lead.yards end
      bearing = b
    end
  end
  local which = point and not travel and (" (" .. kind .. " " .. point .. " of " .. count .. ")") or ""
  arrowArt:Hide()
  if spawn and yards and yards <= Q.arrived("spawn") then
    arrive(key .. ":" .. spawnName, goal, spawnName .. " nearby")
    return
  elseif yards and yards <= Q.arrived("npc") and not travel then
    if goal.errand and not goal.arrivedAt then goal.arrivedAt = GetTime() end
    local npc = which == "" and type(goal.npc) == "string" and Q.plain(goal.npc) or nil
    arrive(key, goal, (npc and (npc .. "\n") or "") .. "Arrived" .. which)
    return
  end
  leave()
  if bearing then aim = lead and lead.aim or spawn or step end
  if spawn and bearing then
    arrowBearing, arrowCaption, arrowFacing = bearing, spawnName .. " - " .. math.floor(yards + 0.5) .. " yd", false
    turnArrow()
  elseif travel and yards and yards <= Q.arrived("leg") then
    arrowText:SetText(travel)
  elseif bearing then
    arrowBearing, arrowFacing = bearing, false
    local distance = yards and (math.floor(yards + 0.5) .. " yd" .. eta(yards)) or ""
    if travel then
      -- every leg shows how far it is: a road's gate or a zone hub's flight master too
      arrowCaption = travel .. (distance ~= "" and ("\n" .. distance) or "")
    elseif goal.errand then
      arrowCaption = Q.plain(goal.label or goal.npc) .. "\n" .. distance .. which
    else
      arrowCaption = travel or (distance .. which)
    end
    turnArrow()
  else
    arrowText:SetText(travel or (x and "Map scale unavailable" or "Position unavailable"))
  end
end

local ACTION = { accept = "Accept", complete = "Complete", turnin = "Turn in", ["goto"] = "Travel",
  fly = "Fly", getfp = "Flight path", sethearth = "Bind hearthstone", hearth = "Hearth",
  boat = "Boat", train = "Train", buy = "Buy", use = "Use", grind = "Level up", dungeon = "Dungeon", note = "Note",
  abandon = "Abandon", collect = "Collect", plan = "Dungeon ahead", boss = "Boss", elite = "Elite quest", rep = "Reputation" }

function Q.label(step)
  if step.type == "hearth" and step.bind then return "Return to " .. step.bind end
  local verb = ACTION[step.type]
  -- a Fly step says Fly only when the arrow's way is a flight (Q.flyWay; Quests.lua's Q.text says how)
  if step.type == "fly" and Q.flyWay then
    local way = Q.flyWay(step)
    verb = way == "ride" and "Ride" or way == "travel" and "Travel" or verb
  end
  local name = step.name or step.flight
  -- a trainer visit names its level ("Train - Level 4 spells"), not a half sentence
  if not name and step.type == "train" then name = Q.trainTitle(step) end
  -- a shopping or gathering stop names its item ("Buy - Expired Poison"), never a bare verb
  if not name and (step.type == "buy" or step.type == "collect") then
    local item = step.item or (type(step.items) == "table" and type(step.items[1]) == "table" and step.items[1][1])
    local info = item and ns.itemInfo(item)
    if type(info) == "string" and info ~= "" then
      name = Q.plain(info)
      if type(step.items) == "table" and #step.items > 1 then name = name .. " and more" end
    end
  end
  return name and (verb .. " - " .. name) or verb
end

function Q.bossSkipLabel(step)
  if step.optionalBoss then return step.optionalBoss == "rare" and "Skip rare" or "Skip boss" end
end

-- One objective as a checklist row: the goal, its count and whether it's done. The log says
-- "2/10 Mottled Raptor slain" (Forever), "Mottled Raptor slain: 2/10" (classic) or has no count.
-- `flat` keeps the log's own words for Q.detail (the Quests tab and tooltips).
local function goalBlock(obj, small, indent)
  local text = type(obj) == "table" and obj.text or obj
  if type(text) ~= "string" then return end
  local raw = Q.plain(text)
  local have, need, name = raw:match("^(%d+)%s*/%s*(%d+)%s+(.+)$")
  if not have then name, have, need = raw:match("^(.-):?%s+(%d+)%s*/%s*(%d+)%.?$") end
  local done = type(obj) == "table" and (obj.finished == true or obj.finished == 1) or false
  have, need = tonumber(have), tonumber(need)
  if have and need and have >= need then done = true end
  return { kind = "goal", text = (name and name ~= "") and name or raw, count = have and (have .. "/" .. need),
    started = (have or 0) > 0, done = done, small = small, indent = indent, flat = raw }
end

-- A quest's objectives from the log (all, or the unfinished ones; `index` = just that one), else
-- the step's own `objectives`. Returns how many it added.
local function addGoals(out, entry, index, fallback, incompleteOnly, small, indent)
  local n = 0
  for i, obj in ipairs(entry and entry.objectives or {}) do
    if (not index or i == index) and type(obj.text) == "string" and
        (not incompleteOnly or (obj.finished ~= true and obj.finished ~= 1)) then
      local b = goalBlock(obj, small, indent)
      if b then out[#out + 1] = b; n = n + 1 end
    end
  end
  if n > 0 then return n end
  for _, text in ipairs(fallback or {}) do
    local b = goalBlock(text, small, indent)
    if b then out[#out + 1] = b; n = n + 1 end
  end
  return n
end

-- A reputation step's detail: where you stand, what's left, and what your bags are worth.
function Q.repLines(step)
  local lines = {}
  local toGo, st = Q.repToGo(step)
  local target = Q.STANDINGS[step.standing or 0] or "the goal"
  if not st then
    lines[1] = "Your standing with " .. (step.factionName or "this faction") .. " isn't known yet: open the Reputation pane once."
    return lines
  end
  if st.standing == 8 then
    lines[1] = "Standing: Exalted."
  else
    lines[1] = "Standing: " .. st.label .. ", " .. ns.thousands(st.value) .. " / " .. ns.thousands(st.size) .. "."
  end
  if toGo and toGo > 0 then
    lines[#lines + 1] = ns.thousands(toGo) .. " reputation to " .. target .. (step.value and step.value > 0 and " " .. ns.thousands(step.value) or "") .. "."
    local per = step.per
    if per and per[1] and per[2] and step.itemName then
      local have = step.item and Q.itemCount(step.item) or 0
      local hands = math.ceil(toGo / per[2])
      local need = hands * per[1]
      lines[#lines + 1] = per[1] .. " " .. step.itemName .. " = " .. per[2] .. " reputation. You have " .. have
        .. (have >= need and ": enough to get there." or "; about " .. ns.thousands(need - have) .. " more to go.")
    end
  end
  return lines
end

-- XP for grind steps: the last five kills (CHAT_MSG_COMBAT_XP_GAIN) estimate the kills left.
local killXP = {}

local function noteKill(msg)
  if type(msg) ~= "string" or not msg:find("dies", 1, true) then return end
  local digits = msg:match("(%d[%d,%.]*) experience")
  local n = digits and tonumber((digits:gsub("[,%.]", "")))
  if not n or n <= 0 then return end
  killXP[#killXP + 1] = n
  if #killXP > 5 then table.remove(killXP, 1) end
end

-- XP waiting in finished quests in your log (GetQuestLogRewardXP by quest ID).
local function readyQuestXP()
  local total = 0
  for id, entry in pairs(Q.logEntries()) do
    if entry.ready then total = total + (tonumber((try(GetQuestLogRewardXP, id))) or 0) end
  end
  return total
end

local function grindLines(step, level)
  local cur, max, rested = Q.xp()
  if not cur then return {} end
  local lines = { "XP " .. cur .. " / " .. max .. " (" .. math.floor(cur * 100 / max) .. "%)" }
  local need, goal
  if step.xp and step.level == level then
    need, goal = math.ceil(step.xp * max) - cur, math.floor(step.xp * 100 + 0.5) .. "% of level " .. level
  else
    need, goal = max - cur, "level " .. (level + 1)
  end
  if need > 0 then
    local kills = ""
    if #killXP > 0 then
      local sum = 0
      for _, n in ipairs(killXP) do sum = sum + n end
      kills = ", about " .. math.ceil(need * #killXP / sum) .. " kills"
    end
    lines[#lines + 1] = need .. " XP to " .. goal .. kills
  end
  if rested > 0 then lines[#lines + 1] = "Rested: " .. rested .. " XP" end
  local waiting = readyQuestXP()
  if waiting > 0 then lines[#lines + 1] = "Ready turn-ins: about " .. waiting .. " XP" end
  return lines
end

-- Collect and buy steps: what your bags hold of what the step wants (with `items`, the first one
-- still short).
local function itemCounts(step)
  if not (step.type == "collect" or step.type == "buy") then return end
  if step.item then
    local have, need = Q.itemCount(step.item), step.count or 1
    if have < need or not step.items then return have, need end
  end
  local last
  for _, pair in ipairs(type(step.items) == "table" and step.items or {}) do
    local have, need = Q.itemCount(pair[1]), pair[2] or 1
    if have < need then return have, need end
    last = { have, need }
  end
  if last then return last[1], last[2] end
end

local function itemGoal(text, have, need, small, flat)
  return { kind = "goal", text = text, count = have .. "/" .. need, started = have > 0, done = have >= need,
    small = small, flat = flat }
end

-- One item to have on you, with its icon: "[icon] Mithril Casing  0/1", ticked once your bags hold it.
function Q.bagGoal(item, count, name, small)
  local have, need = Q.itemCount(item) or 0, count or 1
  local stored = have < need and (ns.itemCount(item, true) or 0) >= need
  local b = itemGoal(name .. (stored and " (in your bank)" or ""), have, need, small,
    name .. ": " .. have .. "/" .. need .. " in your bags" .. (stored and ", the rest in your bank." or "."))
  b.icon = try(C_Item and C_Item.GetItemIconByID, item) or try(GetItemIcon, item) or ns.QUESTION_ICON
  return b
end

-- What the step's NPC asks you to bring, or a buy or collect step's items (`needs = { { itemID, count, name } }`), for the top of the step.
function Q.needGoals(step)
  local out = {}
  for _, n in ipairs(step.needs or {}) do out[#out + 1] = Q.bagGoal(n[1], n[2], n[3]) end
  return out
end

-- Sticky goals the route has passed: each with its progress, under ON THE WAY. `shown` = the step
-- itself already lists these items.
local function addStickies(out, shown)
  local list = {}
  for _, row in ipairs(Q.stickies()) do
    local listed
    for _, n in ipairs(shown or {}) do listed = listed or n[1] == row.step.item end
    if not listed then list[#list + 1] = row end
  end
  if #list == 0 then return end
  out[#out + 1] = { kind = "heading", text = "On the way" }
  for _, row in ipairs(list) do
    local step = row.step
    local have, need = itemCounts(step)
    if step.keepFor then
      out[#out + 1] = Q.bagGoal(step.item, step.count, step.name, true)
    elseif have then
      out[#out + 1] = itemGoal(Q.label(step), have, need, true,
        Q.label(step) .. ": You have " .. have .. "/" .. need .. ".")
    else
      out[#out + 1] = { kind = "quest", text = Q.label(step) }
      if step.type == "complete" then
        addGoals(out, Q.log(step.quest), step.objectiveIndex, step.objectives, true, true, 12)
      end
    end
  end
end

-- Elites and rares near the current step (QuestDangerData.lua; Settings > Warn about elites and
-- rares): hostile to you, within 90 yd of the step's spot, and not outleveled (elites, rare elites
-- and bosses until 3 levels past their top level, rares until 1).
local DANGER_YARDS = 90
local KIND_LABEL = { elite = "Elite", rareelite = "Rare elite", boss = "Boss", rare = "Rare" }

-- NPCs your route has you talk to (quest givers, flight masters) are on your side, whatever the
-- quest database says: Forever's Farholde Keep flight master was listed as an elite to watch.
local talkTo, talkToRows = {}, nil
local function routeNPC(rows, name)
  if talkToRows ~= rows then
    talkTo, talkToRows = {}, rows
    for _, row in ipairs(rows or {}) do
      local npc = row.step and row.step.npc
      if type(npc) == "string" then talkTo[npc] = true end
    end
  end
  return talkTo[name]
end

local function dangerText(step)
  if ns.db().noDangerWarnings or type(ns.questDanger) ~= "table" then return end
  local spot = Q.waypoint(step)
  local list = spot and spot.map and spot.x and ns.questDanger[spot.map]
  if not list then return end
  local rows, _, _, level = Q.rows()
  local faction = tostring(try(UnitFactionGroup, "player") or ""):sub(1, 1)
  local found = {}
  for _, d in ipairs(list) do
    local name, low, high, kind, friendly = d[1], d[2], d[3], d[4], d[5] or ""
    local mine = (faction ~= "" and friendly:find(faction, 1, true)) or routeNPC(rows, name)
    if not mine and level <= high + (kind == "rare" and 1 or 3) then
      for k = 1, #d.spots - 1, 2 do
        local _, yards = Q.vector({ map = spot.map, x = d.spots[k], y = d.spots[k + 1] }, spot.map, spot.x, spot.y)
        if yards and yards <= DANGER_YARDS then
          found[#found + 1] = (KIND_LABEL[kind] or "Elite") .. " " .. name .. " ("
            .. (low == high and low or (low .. "-" .. high)) .. ")"
          break
        end
      end
    end
  end
  if #found == 0 then return end
  local more = #found > 3 and (" and " .. (#found - 3) .. " more") or ""
  while #found > 3 do table.remove(found) end
  return "Watch out here: " .. table.concat(found, ", ") .. more .. "."
end

-- The step's detail as pieces, top to bottom. Kinds: note (`tone` warn/gold/dim), text (the step's
-- instruction), goal (`text`, `count` "2/10", `done`, `small`, `indent`), heading, quest (a quest's
-- name above its goals), tactic (the mechanic name and response), info, danger and chain.
-- withStickies is set by the step window; focus (Q.dungeonFocus) keeps a dungeon step to itself: a
-- boss card is the plan and the mechanics, other steps drop quests nearby, dangers and sticky goals.
-- Your dungeon role for the boss plans (DungeonRoles.lua): Settings > Group > My dungeon role
-- (db.dungeonRole), else the role the group finder gave you, else your talent path's role.
Q.ROLE_ORDER = { "tank", "heal", "dps" }
Q.ROLE_LABELS = { tank = "Tank", heal = "Healer", dps = "Damage" }
Q.GROUP_ROLES = { TANK = "tank", HEALER = "heal", DAMAGER = "dps" }

Q.DAMAGE_CLASSES = { MAGE = true, ROGUE = true, HUNTER = true, WARLOCK = true }
Q.ROLE_SOURCES = { setting = "your setting", group = "the group finder", class = "your class",
  talents = "your talent path", guide = "your class guide's path" }
-- -> role, source (a Q.ROLE_SOURCES key). A custom talent path counts as the path closest to it; a path
-- you never chose ("default") still counts, but says so ("guide") so the player knows to correct it.
function Q.dungeonRole()
  local saved = ns.db().dungeonRole
  if Q.ROLE_LABELS[saved] then return saved, "setting" end
  local assigned = Q.GROUP_ROLES[Q.try(UnitGroupRolesAssigned, "player") or ""]
  if assigned then return assigned, "group" end
  local _, class = Q.try(UnitClass, "player")
  if Q.DAMAGE_CLASSES[class] then return "dps", "class" end
  local path = ns.macroPath and ns.macroPath() or (ns.talentPath and ns.talentPath())
  local role = type(path) == "table" and type(path.role) == "string" and path.role:lower() or ""
  local how = ns.talentPathKey and select(2, ns.talentPathKey())
  local source = how == "default" and "guide" or "talents"
  if role == "tank" then return "tank", source end
  if role == "healer" then return "heal", source end
  if role:find("damage") then return "dps", source end
end

-- "Tank (from your talent path)" for Auto's pick, nil when none is known.
function Q.dungeonRoleText()
  local role, source = Q.dungeonRole()
  if not role then return nil end
  return Q.ROLE_LABELS[role] .. " (from " .. (Q.ROLE_SOURCES[source] or "your setting") .. ")"
end
ns.dungeonRoleText = Q.dungeonRoleText

-- Settings > Group > My dungeon role: 1 = Auto, then Tank, Healer, Damage.
ns.DUNGEON_ROLE_LABELS = { "Auto", "Tank", "Healer", "Damage" }
ns.DUNGEON_ROLE_TIPS = {
  "Your group finder role, else your class (mages, rogues, hunters and warlocks deal damage), else your talent path's role.",
  "Boss steps show the tank's job first.", "Boss steps show the healer's job first.", "Boss steps show the damage dealer's job first.",
}
function ns.dungeonRoleIndex()
  local saved = ns.db().dungeonRole
  for i, key in ipairs(Q.ROLE_ORDER) do if key == saved then return i + 1 end end
  return 1
end
function ns.setDungeonRole(i)
  ns.db().dungeonRole = Q.ROLE_ORDER[(tonumber(i) or 1) - 1]
  ns.questRefresh()
end

-- The boss plan for each role, yours first: { { key, label, text, mine } }.
function Q.bossRoleLines(step)
  local roles, out = step and step.roles, {}
  if type(roles) ~= "table" then return out end
  local mine = Q.dungeonRole()
  if mine and roles[mine] then out[1] = { key = mine, label = Q.ROLE_LABELS[mine], text = roles[mine], mine = true } end
  for _, key in ipairs(Q.ROLE_ORDER) do
    if key ~= mine and roles[key] then out[#out + 1] = { key = key, label = Q.ROLE_LABELS[key], text = roles[key] } end
  end
  return out
end

function Q.detailBlocks(step, requiredFor, withStickies, focus)
  local out = {}
  local function add(block) out[#out + 1] = block end
  if step.type == "plan" then add({ kind = "text", text = Q.planText(step) }); return out end
  if step.type == "elite" then add({ kind = "text", text = Q.eliteText(step) }); return out end
  if step.type == "boss" and step.optionalBoss then
    local warning = step.skipBossTip or (step.optionalBoss == "rare"
      and "Optional spawn. Skip rare if you don't see the boss." or "Optional encounter. Use Skip boss if your group passes it.")
    add({ kind = "note", tone = "warn", text = warning })
  end
  local _, _, _, level = Q.rows()
  if requiredFor then add({ kind = "note", tone = "warn", text = "Required for " .. requiredFor.name .. "." }) end
  if Q.awaitingPickup(step) then add({ kind = "note", tone = "warn", text = "Pick up this quest first." }) end
  if Q.failed(step) then
    add({ kind = "note", tone = "warn", text = "This quest has failed. Abandon it in your quest log, and the guide takes you back to pick it up again." })
  end
  if step.type == "accept" and not Q.log(step.quest) then
    local count, max = Q.logCapacity()
    if max and count >= max then
      add({ kind = "note", tone = "warn", text = "Your quest log is full (" .. count .. "/" .. max .. ")."
        .. " Turn in or abandon a quest first: Quests > Quest log lists ones you can drop." })
    end
  end
  if step.min and level < step.min then add({ kind = "note", tone = "warn", text = "Requires level " .. step.min .. "." }) end
  local bossFocus = withStickies and step.type == "boss" and focus
  local hasAbilities = step.abilities and #step.abilities > 0
  if step.type == "boss" and step.where then add({ kind = "note", tone = "head", text = "Where: " .. step.where }) end
  for _, b in ipairs(Q.needGoals(step)) do add(b) end
  add({ kind = "text", text = Q.text(step) })
  -- The step window shows your own job only (when your role is known); the boss page shows all three.
  local roleLines = step.type == "boss" and Q.bossRoleLines(step) or {}
  if roleLines[1] then
    local onlyMine = withStickies and roleLines[1].mine
    add({ kind = "heading", text = onlyMine and "Your job" or "By role" })
    local _, source = Q.dungeonRole()
    if onlyMine and source ~= "setting" then
      add({ kind = "note", tone = "dim", text = "Auto: " .. Q.dungeonRoleText() .. ". Change it in Settings > Group." })
    end
    for i, r in ipairs(roleLines) do
      if i == 1 or not onlyMine then
        add({ kind = "tactic", name = r.label .. (r.mine and not onlyMine and " (you)" or ""), text = r.text,
          flat = r.label .. " - " .. r.text })
      end
    end
  end
  if hasAbilities then
    add({ kind = "heading", text = "Watch for" })
    for _, ability in ipairs(step.abilities) do
      add({ kind = "tactic", name = ability[1], text = ability[2], flat = ability[1] .. " - " .. ability[2] })
    end
  end
  if bossFocus then return out end
  if step.type == "complete" then addGoals(out, Q.log(step.quest), step.objectiveIndex, step.objectives) end
  local have, need = itemCounts(step)
  if have and not step.needs then add(itemGoal("In your bags", have, need, false, "You have " .. have .. "/" .. need .. ".")) end
  if step.type == "grind" and step.level then
    for _, line in ipairs(grindLines(step, level)) do add({ kind = "info", text = line }) end
  end
  if step.type == "rep" then
    for _, line in ipairs(Q.repLines(step)) do add({ kind = "info", text = line }) end
  end
  if focus then return out end
  local danger = withStickies and dangerText(step)
  if danger then add({ kind = "danger", text = danger }) end
  local alsoShown
  for _, id in ipairs(step.also or {}) do
    local entry = Q.incomplete(id)
    if entry and entry.title then
      if not alsoShown then add({ kind = "heading", text = "While you're here" }); alsoShown = true end
      add({ kind = "quest", text = entry.title })
      addGoals(out, entry, nil, nil, true, true, 12)
    end
  end
  if withStickies then addStickies(out, step.needs) end
  local part, length, run = Q.chainInfo(step.quest)
  if part then
    add({ kind = "chain", text = "Chain: part " .. part .. " of " .. length .. (run and (", leads to " .. run.title) or "") .. "." })
  end
  -- step.uncertain (a verification note) stays in the data for us; players never see it.
  return out
end

-- The same as plain lines, for the Quests tab's step card and route tooltips.
function Q.detail(step, requiredFor, withStickies)
  local lines = {}
  for _, b in ipairs(Q.detailBlocks(step, requiredFor, withStickies)) do lines[#lines + 1] = b.flat or b.text end
  return Q.plain(table.concat(lines, "\n"))
end

-- A step the game finished (not Next/Back or a jump) plays the map ping, like a quest objective,
-- on the Master channel so a low effects volume doesn't hide it. Counted for /codex debug.
local sounds = { n = 0 }
local function completionSound(row)
  local done = lastRow and row ~= lastRow and not quiet and lastRow.state == "done"
  local finished = lastRow
  lastRow, quiet = row, false
  if done and viewer and viewer.glowAnim then
    viewer.glowAnim:Stop()
    viewer.glowAnim:Play()
  end
  if done and not ns.db().questNoSound and type(PlaySound) == "function" then
    sounds.n, sounds.last = sounds.n + 1, Q.plain(Q.label(finished.step))
    pcall(PlaySound, SOUNDKIT and SOUNDKIT.MAP_PING or 3175, "Master")
  end
  -- Settings > Say steps I finish in party chat (said at the end of this refresh)
  if done then ns.partyStepDone(finished.step) end
end

-- The use-item button: a secure button beside the step window that uses the current
-- step's quest item (the quest log's own usable item, else the step's `item`, an ID or
-- a name). Secure frames can't change in combat, so changes wait for PLAYER_REGEN_ENABLED.
-- A hearth step offers the Hearthstone, but only when it is set to the step's town.
local HEARTHSTONE = 6948
local function stepItem(step)
  if not step then return end
  if step.type == "boss" then
    for _, row in ipairs(Q.stickies()) do
      local id, icon = stepItem(row.step)
      if id then return id, icon end
    end
    return
  end
  if step.type == "hearth" then
    if not step.bind or Q.boundTo(step.bind) then return HEARTHSTONE end
    return
  end
  local entry = step.quest and Q.log(step.quest)
  if entry and entry.index then
    local link, icon = try(GetQuestLogSpecialItemInfo, entry.index)
    local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    if id then return id, icon end
  end
  -- useItem: what you use to get the item the step counts, or a list used one after the other
  -- (a pouch, then what was in it): the first one in your bags.
  if type(step.useItem) == "table" then
    for _, id in ipairs(step.useItem) do
      if Q.itemCount(id) > 0 then return id end
    end
    return
  end
  return step.useItem or step.item
end

local itemCount = Q.itemCount

local function itemTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  local shown = type(self.item) == "number" and try(GameTooltip.SetItemByID, GameTooltip, self.item)
  if self.spell then shown = try(GameTooltip.SetSpellByID, GameTooltip, self.spell) end
  if not shown then GameTooltip:SetText(Q.plain(tostring(self.label or self.item or "Quest item"))) end
  if self.label then GameTooltip:AddLine(Q.plain(self.label)) end
  GameTooltip:AddLine("Click to use it. Key Bindings > AddOns can give it a key.")
  GameTooltip:Show()
end

local function makeItemButton()
  local ok, b = pcall(CreateFrame, "Button", "LevelingCodexQuestItem", UIParent, "SecureActionButtonTemplate")
  if not ok or not b then itemButton = false; return end
  itemButton = b
  b:SetSize(40, 40)
  b:SetFrameStrata("MEDIUM")
  b:RegisterForClicks("AnyUp", "AnyDown") -- Forever follows retail's key-down setting
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  local border = b:CreateTexture(nil, "OVERLAY")
  border:SetSize(66, 66)
  border:SetPoint("CENTER", 0, -1)
  if A.hasFile("Interface\\Buttons\\UI-Quickslot2") then border:SetTexture("Interface\\Buttons\\UI-Quickslot2") end
  if A.hasFile("Interface\\Buttons\\ButtonHilight-Square") then
    try(b.SetHighlightTexture, b, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
  end
  b.count = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.count:SetPoint("BOTTOMRIGHT", -3, 3)
  b.cooldownText = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.cooldownText:SetPoint("CENTER", 0, 0)
  b:SetScript("OnUpdate", function(self)
    local start, duration = Q.itemCooldown(self.item)
    local left = start and duration and math.max(0, start + duration - GetTime()) or 0
    self.cooldownText:SetText(left >= 60 and (math.ceil(left / 60) .. "m") or left > 0 and tostring(math.ceil(left)) or "")
    if self.icon.SetDesaturated then try(self.icon.SetDesaturated, self.icon, left > 0) end
  end)
  b:SetScript("OnEnter", itemTooltip)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  b:Hide()
end

-- The target button: a secure macro button under the item button that targets the current
-- step's quest giver, or on an objective step the creatures it needs (QuestMobData.lua, or the
-- step's own `mobs`). Same combat rules as the item button.
local targetButton -- false = the client can't make one
local TARGET_TYPES = { accept = true, turnin = true, buy = true }
local MACRO_LIMIT = 255

-- Each secure button has its own side and offsets, in UIParent units. Keep the old left
-- positions by default. Never anchor a protected button to the movable step window.
local BUTTON_LAYOUT_KEYS = { item = "questItemLayout", target = "questTargetLayout" }
local BUTTON_SIDES = { left = true, right = true, top = true, bottom = true }
function ns.questButtonOffsetLimit()
  -- Enough room to drag across the screen, including when the UI is scaled down.
  return math.max(300, tonumber(try(UIParent.GetWidth, UIParent)) or 0, tonumber(try(UIParent.GetHeight, UIParent)) or 0)
end
local function buttonOffset(value)
  local n = tonumber(value) or 0
  if n ~= n then n = 0 end
  local limit = ns.questButtonOffsetLimit()
  return math.floor(math.max(-limit, math.min(limit, n)) + 0.5)
end

function ns.questButtonLayout(kind)
  local value = ns.db()[BUTTON_LAYOUT_KEYS[kind]]
  local layout = type(value) == "table" and value or {}
  return BUTTON_SIDES[layout.side] and layout.side or "left", buttonOffset(layout.x), buttonOffset(layout.y)
end

function ns.setQuestButtonLayout(kind, side, x, y)
  local key = BUTTON_LAYOUT_KEYS[kind]
  if not key then return end
  ns.db()[key] = { side = BUTTON_SIDES[side] and side or "left", x = buttonOffset(x), y = buttonOffset(y) }
  updateItemButton()
end

function ns.resetQuestButtonLayout(kind)
  local key = BUTTON_LAYOUT_KEYS[kind]
  if not key then return end
  ns.db()[key] = nil
  updateItemButton()
end

function ns.placeQuestButtons() updateItemButton() end

local function placeStepButton(button, kind)
  local side, dx, dy = ns.questButtonLayout(kind)
  local left, top = try(viewer.GetLeft, viewer), try(viewer.GetTop, viewer)
  button:ClearAllPoints()
  if not left or not top then
    button:SetPoint("CENTER", UIParent, "CENTER", -260 + dx, (kind == "item" and 80 or 30) + dy)
    return "CENTER", -260 + dx, (kind == "item" and 80 or 30) + dy
  end
  local s = tonumber(viewer:GetScale()) or 1
  local isItem = kind == "item"
  local inset, gap = isItem and 26 or 72, isItem and 6 or 10
  local point, x, y
  if side == "right" then
    point, x, y = "TOPLEFT", (left + viewer:GetWidth()) * s + gap, (top - inset) * s
  elseif side == "top" or side == "bottom" then
    -- Horizontal rows above/below the panel; reserve a slot for each button so they
    -- don't jump when an item runs out or the step stops offering a target.
    point = side == "top" and "BOTTOMLEFT" or "TOPLEFT"
    x = left * s + (isItem and 8 or 56)
    y = side == "top" and top * s + 10 or (top - viewer:GetHeight()) * s - 10
  else
    point, x, y = "TOPRIGHT", left * s - gap, (top - inset) * s
  end
  button:SetPoint(point, UIParent, "BOTTOMLEFT", x + dx, y + dy)
  return point, x + dx, y + dy
end

-- Non-secure handles cover the action buttons while positioning them, so dragging never
-- uses an item or targets a creature. They also preview a button absent from this step.
-- Only the offsets persist: a new session starts with dragging locked.
local buttonDragging, buttonMovers = false, {}
function ns.questButtonsUnlocked() return buttonDragging end
function ns.toggleQuestButtonDragging()
  buttonDragging = not buttonDragging
  if buttonDragging then ns.showQuestViewer() end
  updateItemButton()
end

local function makeButtonMover(kind)
  local name = kind == "item" and "Quest item" or "Target"
  local mover = CreateFrame("Frame", kind == "item" and "LevelingCodexQuestItemMover" or "LevelingCodexQuestTargetMover", UIParent)
  local size = kind == "item" and 40 or 32
  mover:SetSize(size, size)
  mover:SetFrameStrata("DIALOG")
  mover:SetMovable(true)
  mover:SetClampedToScreen(true)
  mover:EnableMouse(true)
  mover:RegisterForDrag("LeftButton")
  mover.fill = mover:CreateTexture(nil, "BACKGROUND")
  mover.fill:SetAllPoints()
  mover.label = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  mover.label:SetFont("Fonts\\FRIZQT__.TTF", 10, "")
  mover.label:SetPoint("CENTER")
  mover.label:SetText(kind == "item" and "Item" or "Target")
  mover:SetScript("OnEnter", function(self)
    local GameTooltip = ns.art.openTip(self, "ANCHOR_TOP", name .. " button position")
    GameTooltip:AddLine("Drag to move it. Lock button dragging in Settings or Quests > Setup when finished.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  mover:SetScript("OnLeave", function() ns.art.hideTip() end)
  mover:SetScript("OnDragStart", function(self)
    if not buttonDragging or inCombat or try(InCombatLockdown) ~= false then return end
    self.dragging = true
    self:StartMoving()
    ns.art.hideTip()
  end)
  mover:SetScript("OnDragStop", function(self)
    if not self.dragging then return end
    self.dragging = nil
    self:StopMovingOrSizing()
    if not buttonDragging or inCombat or try(InCombatLockdown) ~= false then updateItemButton(); return end
    local left, top = try(self.GetLeft, self), try(self.GetTop, self)
    if not left or not top then updateItemButton(); return end
    local side, dx, dy = ns.questButtonLayout(kind)
    -- StartMoving can change the anchor. Convert the dropped screen edges back to this
    -- side's anchor, using the panel's current size in case the step changed during a drag.
    local point, x, y = placeStepButton(self, kind)
    local droppedX = left + (point == "TOPRIGHT" and size or point == "CENTER" and size / 2 or 0)
    local droppedY = top - (point == "BOTTOMLEFT" and size or point == "CENTER" and size / 2 or 0)
    if point == "CENTER" then
      droppedX, droppedY = droppedX - UIParent:GetWidth() / 2, droppedY - UIParent:GetHeight() / 2
    end
    ns.setQuestButtonLayout(kind, side, dx + droppedX - x, dy + droppedY - y)
    ns.refresh()
  end)
  mover:SetScript("OnHide", function(self)
    self.dragging = nil
    self:StopMovingOrSizing()
    if ns.art.tip():IsOwned(self) then ns.art.hideTip() end
  end)
  return mover
end

local function updateButtonMovers()
  local show = buttonDragging and viewer and viewer:IsShown() and not inCombat and try(InCombatLockdown) == false
  for _, kind in ipairs({ "item", "target" }) do
    local mover = buttonMovers[kind]
    if show then
      if not mover then mover = makeButtonMover(kind); buttonMovers[kind] = mover end
      mover.fill:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], 0.95)
      mover.label:SetTextColor(ns.rgba(C.ink))
      if not mover.dragging then placeStepButton(mover, kind) end
      mover:Show()
    elseif mover then mover:Hide() end
  end
end

local function targetName(value)
  local name = type(value) == "string" and Q.plain(value)
  if name and name:find(ns.english and "%a" or "%S") and not name:find("[\n/;]") then return name end
end

local function stepTargets(step)
  if not step then return end
  if TARGET_TYPES[step.type] then
    local rec = ns.questNPCs and ns.questNPCs[step.quest or 0]
    local name = not step.item and not step.startItem and targetName(ns.localNPC(step.npc,
      rec and ((rec.by or {})[step.npc] or (step.type == "accept" and rec.start) or (step.type == "turnin" and rec.finish)) or nil))
    return name and { name }
  end
  if step.type == "boss" then
    if step.targets and ns.english then return step.targets end
    local name = targetName(ns.localNPC((step.name:gsub(" %(.*$", ""))))
    return name and { name }
  end
  if step.type ~= "complete" or not step.quest then return end
  local entry = Q.log(step.quest)
  if entry and entry.ready then return end
  local names = {}
  for _, value in ipairs(step.mobs or (ns.questMobs and ns.questMobs[step.quest]) or {}) do
    names[#names + 1] = targetName(ns.localNPC(value))
  end
  if not ns.english then -- the quest log's own words for who to kill, and the quest's first mob by its ID
    local rec, seen = ns.questNPCs and ns.questNPCs[step.quest], {}
    for _, name in ipairs(names) do seen[name] = true end
    local more = ns.names.killTargets(entry and entry.objectives)
    more[#more + 1] = rec and rec.mob and ns.localNPC(nil, rec.mob) or nil
    for _, value in ipairs(more) do
      local name = targetName(value)
      if name and not seen[name] then names[#names + 1], seen[name] = name, true end
    end
  end
  return #names > 0 and names or nil
end

-- One /targetexact line per creature, as many as fit in a macro. The last line that finds a
-- creature wins, so the most important (the first listed) goes last.
local function targetMacro(names)
  local kept, length = {}, 0
  for _, name in ipairs(names) do
    local add = #"/targetexact " + #name + (#kept > 0 and 1 or 0)
    if length + add > MACRO_LIMIT then break end
    kept[#kept + 1], length = name, length + add
  end
  local lines = {}
  for i = #kept, 1, -1 do lines[#lines + 1] = "/targetexact " .. kept[i] end
  return table.concat(lines, "\n"), kept
end

local function targetTooltip(self)
  local names = self.targets or {}
  local GameTooltip = ns.art.openTip(self, "ANCHOR_LEFT", #names > 1 and "Target the nearest of" or ("Target " .. tostring(names[1])))
  if #names > 1 then GameTooltip:AddLine(table.concat(names, ", "), 1, 1, 1, true) end
  GameTooltip:Show()
end

local function makeTargetButton()
  local ok, b = pcall(CreateFrame, "Button", "LevelingCodexQuestTarget", UIParent, "SecureActionButtonTemplate")
  if not ok or not b then targetButton = false; return end
  targetButton = b
  b:SetSize(32, 32)
  b:SetFrameStrata("MEDIUM")
  b:RegisterForClicks("AnyUp", "AnyDown")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetAllPoints()
  ns.setIcon(b.icon, "Ability_Hunter_SniperShot")
  if A.hasFile("Interface\\Buttons\\ButtonHilight-Square") then
    try(b.SetHighlightTexture, b, "Interface\\Buttons\\ButtonHilight-Square", "ADD")
  end
  b:SetScript("OnEnter", targetTooltip)
  b:SetScript("OnLeave", function() ns.art.hideTip() end)
  -- After the secure macro has targeted: a skull on an enemy, a star on a friend.
  b:HookScript("OnClick", function() ns.markQuestTarget() end)
  b:Hide()
end

-- The target button's marker (Zygor's gap: it marks its targets too). SetRaidTarget is not
-- protected; in a raid only a leader or assistant may mark, so it stays out of raids otherwise.
function ns.markQuestTarget()
  if ns.db().noTargetMark then return end
  if not try(UnitExists, "target") or try(UnitIsDead, "target") or try(UnitIsPlayer, "target") then return end
  if try(IsInRaid) and not (try(UnitIsGroupLeader, "player") or try(UnitIsGroupAssistant, "player")) then return end
  local mark = try(UnitCanAttack, "player", "target") and 8 or 1
  if try(GetRaidTargetIndex, "target") == mark then return end
  try(SetRaidTarget, "target", mark)
end

-- Sparkling quest objects (Zygor's gap): the game draws its loot sparkle on what you can use or
-- loot while its outline effect is off. The outline mode you had is kept to give back.
do
local function cvar(name)
  local v = C_CVar and try(C_CVar.GetCVar, name)
  if v == nil then v = try(GetCVar, name) end
  return v
end
local function setCVar(name, value)
  if C_CVar and C_CVar.SetCVar then return try(C_CVar.SetCVar, name, value) end
  return try(SetCVar, name, value)
end
-- Graphics presets (and settings synced late after login) turn the sparkle off again, so it is
-- put back 5 s after login and 1 s after a graphics or outline change; in combat it waits.
local WATCHED = { graphicsquality = true, raidgraphicsquality = true, graphicsoutlinemode = true,
  outlinemodeshowlooteffectwhendisabled = true }
local watcher, applying, inCombatWait, shownThisGame
local NPC_WINDOWS = { "MerchantFrame", "GossipFrame", "QuestFrame", "TaxiFrame", "MailFrame", "ClassTrainerFrame",
  "AuctionHouseFrame", "BankFrame" }
local function later(sec) ns.after(sec, function() ns.applyQuestSparkle() end) end
local function watch()
  if watcher then return end
  watcher = CreateFrame("Frame")
  pcall(watcher.RegisterEvent, watcher, "CVAR_UPDATE")
  watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
  if ns.perfWatch then ns.perfWatch(watcher, "QuestGuide.lua") end
  watcher:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_REGEN_ENABLED" then
      if inCombatWait then inCombatWait = nil; ns.applyQuestSparkle() end
    elseif not applying and type(name) == "string" and WATCHED[name:lower()] and not ns.db().noQuestSparkle then
      later(1)
    end
  end)
  later(5)
end
function ns.applyQuestSparkle(fromSetting)
  local db = ns.db()
  if cvar("outlineModeShowLootEffectWhenDisabled") == nil then return end
  watch()
  if try(InCombatLockdown) then inCombatWait = true; return end
  -- A CVar write while an NPC window is open can taint the controller's interact: try
  -- again once it closes.
  for _, name in ipairs(NPC_WINDOWS) do
    local f = _G[name]
    if type(f) == "table" and f.IsVisible and f:IsVisible() then later(2); return end
  end
  applying = true
  if not db.noQuestSparkle then
    shownThisGame = true
    local mode = cvar("graphicsOutlineMode")
    if db.sparkleOutline == nil and mode and mode ~= "0" then db.sparkleOutline = mode end
    if mode ~= "0" then setCVar("graphicsOutlineMode", "0") end
    if cvar("outlineModeShowLootEffectWhenDisabled") ~= "1" then setCVar("outlineModeShowLootEffectWhenDisabled", "1") end
    db.sparkleSet = true
  elseif db.sparkleSet then
    -- Only undo what the Codex set: another add-on may keep the sparkle on itself.
    setCVar("graphicsOutlineMode", db.sparkleOutline or "1")
    setCVar("outlineModeShowLootEffectWhenDisabled", "0")
    db.sparkleOutline, db.sparkleSet = nil, nil
    -- The game keeps drawing the sparkle until it restarts (ForeverLootSparkles found the same).
    if fromSetting and shownThisGame then
      ns.sayAs("quests", "restart the game to take the sparkles away: /reload is not enough.")
    end
  end
  applying = false
end
end

local function updateTargetButton()
  if targetButton == false then return end
  local row = viewer and viewer:IsShown() and Q.current()
  local names = not ns.db().noQuestTarget and stepTargets(row and row.step)
  if not names then
    if targetButton then targetButton:Hide() end
    return
  end
  if not targetButton then
    makeTargetButton()
    if not targetButton then return end
  end
  local macro, kept = targetMacro(names)
  targetButton:SetAttribute("type", "macro")
  targetButton:SetAttribute("macrotext", macro)
  targetButton.targets = kept
  placeStepButton(targetButton, "target")
  targetButton:Show()
end

updateItemButton = function()
  updateButtonMovers()
  if itemButton == false and targetButton == false then return end
  if inCombat or try(InCombatLockdown) ~= false then itemPending = true; return end
  itemPending = false
  updateTargetButton()
  if itemButton == false then return end
  local row = viewer and viewer:IsShown() and Q.current()
  local item, icon = stepItem(row and row.step)
  -- The arrow says to hearth or teleport (QuestTravel.lua): the button offers it meanwhile.
  local shortcut = row and Q.shortcutUse and Q.shortcutUse()
  if shortcut and shortcut.item and itemCount(shortcut.item) > 0 then item, icon = shortcut.item, nil end
  if shortcut and shortcut.spell and not ns.db().noQuestItem then
    if not itemButton then
      makeItemButton()
      if not itemButton then return end
    end
    itemButton:SetAttribute("type", "spell")
    itemButton:SetAttribute("spell", shortcut.spell)
    itemButton.item, itemButton.spell, itemButton.label = nil, shortcut.spell, shortcut.label
    local spellIcon = try(C_Spell and C_Spell.GetSpellTexture, shortcut.spell) or try(GetSpellTexture, shortcut.spell)
    if not spellIcon or itemButton.icon:SetTexture(spellIcon) == false then itemButton.icon:SetTexture(ns.QUESTION_ICON) end
    itemButton.count:SetText("")
    placeStepButton(itemButton, "item")
    itemButton:Show()
    return
  end
  local count = item and itemCount(item) or 0
  if not item or count == 0 or ns.db().noQuestItem then
    if itemButton then itemButton:Hide() end
    return
  end
  if not itemButton then
    makeItemButton()
    if not itemButton then return end
  end
  itemButton:SetAttribute("type", "item")
  itemButton:SetAttribute("item", type(item) == "number" and ("item:" .. item) or item)
  itemButton.item, itemButton.spell = item, nil
  itemButton.label = shortcut and shortcut.item == item and shortcut.label or nil
  icon = icon or try(C_Item and C_Item.GetItemIconByID, item) or try(GetItemIcon, item)
  if not icon or itemButton.icon:SetTexture(icon) == false then itemButton.icon:SetTexture(ns.QUESTION_ICON) end
  itemButton.count:SetText(count > 1 and tostring(count) or "")
  placeStepButton(itemButton, "item")
  itemButton:Show()
end

-- The map pin (Settings > Pin the current step on the map): the game's own map waypoint on the
-- current step's spot, when the client has one. A waypoint you placed yourself is never replaced.
local pinned -- the point the Codex set last: { map, x, y } in 0-1

local function samePoint(a, map, x, y)
  return a and a.map == map and math.abs(a.x - x) < 0.0005 and math.abs(a.y - y) < 0.0005
end

local function userWaypoint()
  local point = try(C_Map.GetUserWaypoint)
  local pos = type(point) == "table" and point.position
  if type(pos) ~= "table" then return end
  local x, y = pos.x, pos.y
  if type(pos.GetXY) == "function" then x, y = try(pos.GetXY, pos) end
  if type(x) == "number" and type(y) == "number" then return point.uiMapID, x, y end
end

-- The waypoint the Codex set ({ map, x, y } in 0-1), while it's still the game's user waypoint and
-- the game's arrow tracks it (where the client can say): the minimap leaves the rim to that arrow.
-- read at most every 0.15 s (the minimap asks twenty times a second; the waypoint rarely moves)
Q.pinSpotCache = { out = {} } -- (QuestGuide.lua's main chunk is at Lua's 200-local limit)
function ns.questMapPinSpot()
  if not pinned then return end
  local t, c = type(GetTime) == "function" and GetTime() or nil, Q.pinSpotCache
  if t and c.at and c.pin == pinned and t - c.at < 0.15 and t >= c.at then
    return c.hit and c.out or nil
  end
  c.at, c.pin, c.hit = t, pinned, false
  local ST = C_SuperTrack
  if type(ST) == "table" and type(ST.IsSuperTrackingUserWaypoint) == "function"
      and try(ST.IsSuperTrackingUserWaypoint) == false then return end
  local map, x, y = userWaypoint()
  if map and samePoint(pinned, map, x, y) then
    local out = c.out
    out.map, out.x, out.y = pinned.map, pinned.x, pinned.y
    c.hit = true
    return out
  end
end

-- A waypoint on a spot of your route (a step, its way in or its points) is one the Codex set,
-- perhaps before a /reload made it forget: the game keeps user waypoints, the Codex doesn't.
local routeSpot = { key = nil, hit = false } -- the last waypoint checked, and the answer
local function onRoute(map, x, y)
  local key = map .. ":" .. x .. ":" .. y
  -- the pin the Codex set last before the /reload, on any side trip (a farm's spot, a vendor)
  local last = ns.charDB().questMapPin
  if type(last) == "table" and last.map == map and tonumber(last.x) and tonumber(last.y)
    and math.abs(last.x - x) < 0.0005 and math.abs(last.y - y) < 0.0005 then return true end
  if routeSpot.key == key then return routeSpot.hit end
  local hit = false
  local function near(m, px, py) return m == map and px and math.abs(px / 100 - x) < 0.0005 and math.abs(py / 100 - y) < 0.0005 end
  for _, row in ipairs((Q.rows())) do
    local s = row.step
    if near(s.map, s.x, s.y) then hit = true end
    for _, p in ipairs(s.path or {}) do if near(p[3] or s.map, p[1], p[2]) then hit = true end end
    for _, p in ipairs(s.points or {}) do if near(s.map, p[1], p[2]) then hit = true end end
    if hit then break end
  end
  routeSpot.key, routeSpot.hit = key, hit
  return hit
end

-- The game's own arrow on the minimap's rim (and its marker in the world) points straight at the pin.
-- While the walking map leads round something, that is the wrong way: the pin stays on the map, the
-- game stops tracking it, and the minimap's edge arrow shows where the path goes. `set` = a new pin.
function Q.trackPin(set)
  local ST, c = C_SuperTrack, Q.pinSpotCache
  if type(ST) ~= "table" or type(ST.SetSuperTrackedUserWaypoint) ~= "function" then return end
  local lead = arrowGoal and arrowGoal.lead
  local round = lead and lead.i < lead.line.n
  if not lead and not set and ns.walk and ns.walk.busy() then return end -- still looking: as it is
  if round then
    if (set or not c.untracked) and try(ST.IsSuperTrackingUserWaypoint) ~= false then try(ST.SetSuperTrackedUserWaypoint, false) end
    c.untracked, c.at = true, nil
  elseif set or c.untracked then
    if set or try(ST.IsSuperTrackingAnything) ~= true then try(ST.SetSuperTrackedUserWaypoint, true) end
    c.untracked, c.at = nil, nil
  end
end

local function updateMapPin()
  if not Q.guideEnabled() and not pinned then return end
  if ns.loot and ns.loot.mapTarget and ns.loot.mapTarget() then return end
  local M = C_Map
  if type(M) ~= "table" or type(M.SetUserWaypoint) ~= "function" then return end
  local row = viewer and viewer:IsShown() and Q.current()
  local goal = viewer and viewer:IsShown() and errand or (row and row.step)
  local step = goal and Q.waypoint(goal)
  local want = Q.guidanceMode() == "normal" and not ns.db().noQuestMapPin and step and step.map and step.x and step.y
    and not Q.inInstanceMap()
  local map, x, y = userWaypoint()
  local ours = map and (pinned and samePoint(pinned, map, x, y)
    or Q.guidanceMode() == "normal" and not pinned and onRoute(map, x, y))
  if map and not ours then pinned = nil; return end -- the player's own waypoint
  if not want then
    if ours then try(M.ClearUserWaypoint) end
    pinned = nil
    return
  end
  x, y = step.x / 100, step.y / 100
  if ours and samePoint(pinned, step.map, x, y) then Q.trackPin(); return end
  if try(M.CanSetUserWaypointOnMap, step.map) == false then
    if ours then try(M.ClearUserWaypoint) end
    pinned = nil
    return
  end
  local point = UiMapPoint and try(UiMapPoint.CreateFromCoordinates, step.map, x, y)
  if type(point) ~= "table" then
    point = { uiMapID = step.map, position = try(CreateVector2D, x, y) or { x = x, y = y } }
  end
  try(M.SetUserWaypoint, point)
  pinned = { map = step.map, x = x, y = y }
  ns.charDB().questMapPin = { map = step.map, x = x, y = y }
  Q.trackPin(true)
end

-- The quest tracker (Settings > Track the step's quest): the current step's quest goes on Blizzard's
-- objective tracker. Only a watch the Codex added is ever taken off again.
local watched
local function isWatched(id, index)
  if try(C_QuestLog and C_QuestLog.GetQuestWatchType, id) ~= nil then return true end
  local classic = index and try(IsQuestWatched, index)
  return classic == true or classic == 1
end

local function setWatch(id, index, on)
  if Q.realQuest then id = Q.realQuest(id) end
  local L = C_QuestLog
  if L and type(L.AddQuestWatch) == "function" then
    try(on and L.AddQuestWatch or L.RemoveQuestWatch, id)
  elseif index then
    try(on and AddQuestWatch or RemoveQuestWatch, index)
  end
end

local function updateQuestWatch()
  if not Q.guideEnabled() and try(InCombatLockdown) == true then return end
  local row = viewer and viewer:IsShown() and Q.current()
  local step = row and row.step
  local entry = Q.guidanceMode() == "normal" and step and step.quest and not ns.db().noQuestWatch and Q.log(step.quest)
  local want = entry and (entry.realID or step.quest) or nil
  if watched and watched ~= want then
    local old = Q.log(watched)
    if old then setWatch(watched, old.index, false) end
    watched = nil
  end
  if want and not watched and not isWatched(want, entry.index) then
    setWatch(want, entry.index, true)
    watched = want
  end
end

-- Quests tab > Show on map: the world map at the current step's spot.
function ns.showQuestStepOnMap()
  if not Q.guideEnabled() then return end
  if ns.loot and ns.loot.clearMapTarget then ns.loot.clearMapTarget() end
  local row = Q.current()
  local spot = row and Q.waypoint(row.step)
  local map = spot and spot.map
  if not map then ns.sayAs("quests", "this step has no place on the map."); return end
  -- With Forever's controller UI on, opening a Blizzard panel from add-on code runs the
  -- controller's focus code tainted (the game then blocks its interact target): leave it to you.
  if ns.gamepad and ns.gamepad.inUse and ns.gamepad.inUse() then
    ns.sayAs("quests", "open your world map: the step is pinned there.")
    return
  end
  if type(OpenWorldMap) == "function" then
    try(OpenWorldMap, map)
  elseif type(WorldMapFrame) == "table" then
    if not WorldMapFrame:IsShown() then try(ToggleWorldMap) end
    try(WorldMapFrame.SetMapID, WorldMapFrame, map)
  else
    ns.sayAs("quests", "this client has no world map to open.")
  end
end

-- How many of the next steps the step window lists (the setup card and Settings, 0-10, default 2).
local PREVIEW_MAX = 10

function ns.questPreviewCount()
  local count = math.floor(tonumber(ns.db().questPreview) or 2)
  return math.max(0, math.min(PREVIEW_MAX, count))
end

function ns.setQuestPreview(count)
  ns.db().questPreview = math.max(0, math.min(PREVIEW_MAX, math.floor(tonumber(count) or 2)))
  ns.questRefresh()
end

-- The steps after this one, as UP NEXT. The list runs on into the next sections of the route,
-- each one named where it starts; a side guide (dungeon, special) stops at its own end.
local function addPreview(out, row, i)
  local count = ns.questPreviewCount()
  local upcoming = Q.upcoming(i, math.max(1, count))
  local nextRow = upcoming[1]
  if not nextRow then
    if not row.section.side and Q.autoStep() == row.step then
      out[#out + 1] = { kind = "note", tone = "dim", gap = 6, text = row.section.alternate
        and "Last step in this alternate route." or "Last step in this guide." }
    end
    return
  end
  if count == 0 then return end
  out[#out + 1] = { kind = "heading", text = "Up next" }
  -- one row per step: its icon, its label and how far it is
  local section = row.section
  for n, ahead in ipairs(upcoming) do
    if ahead.section ~= section then
      section = ahead.section
      out[#out + 1] = { kind = "note", tone = "dim", gap = n > 1 and 3 or nil, text = "Next section: " .. section.title }
    end
    out[#out + 1] = { kind = "upnext", step = ahead.step, text = Q.label(ahead.step) }
  end
end

-- The whole trip to a step far away, leg by leg with times (QuestTravel.lua's Q.tripPlan): under the
-- step's text, before UP NEXT. The 0.25 s tick keeps the times live and redraws when a leg is done.
do
local tripShown -- the rows' texts the window lists now
local function tripRows(row)
  if ns.db().noTripPlan or not row or Q.inInstanceMap() or Q.corpse() or not (row.step.map and (row.step.x or row.step.points)) then return end
  local map = Q.position()
  local spot = Q.waypoint(row.step)
  if not spot or not map then return end
  local _, travel = Q.destination(spot, map)
  if not travel then return end
  local rows, total = Q.tripPlan(spot, map, travel, type(row.step.npc) == "string" and Q.plain(row.step.npc) or nil)
  if not rows then return end
  local key = {}
  for i, r in ipairs(rows) do key[i] = r.text end
  return rows, total, table.concat(key, "/")
end

local TRIP_ICON = { fly = { type = "fly" }, boat = { type = "boat" }, hearth = { type = "hearth" }, ["goto"] = { type = "goto" }, last = { type = "goto" } }
function ns.questTripBlocks(out, row)
  local rows, total, key = tripRows(row)
  tripShown = key
  if not rows then return end
  out[#out + 1] = { kind = "heading", text = "The way there - about " .. Q.tripTime(total) }
  for i, r in ipairs(rows) do
    out[#out + 1] = { kind = "upnext", trip = i, step = TRIP_ICON[r.kind], text = r.text, time = Q.tripTime(r.seconds) }
  end
  if Q.flightsUnread((Q.position())) then
    out[#out + 1] = { kind = "note", tone = "dim",
      text = "Open the flight map at any flight master here once: the guide then uses the flight paths you have." }
  end
end

local tripLooked = 0
function ns.questTripTick(shown)
  if ns.db().questCompact or GetTime() - tripLooked < 2 then return end
  tripLooked = GetTime()
  if Q.dungeonFocus(Q.current()) or ns.questErrand() then return end
  local rows, _, key = tripRows(Q.current())
  if key ~= tripShown then ns.questRefreshSoon(); return end
  for _, r in ipairs(shown) do
    if r.trip and rows and rows[r.trip] then r.dist:SetText(Q.tripTime(rows[r.trip].seconds)) end
  end
end
end

-- In a dungeon (Q.dungeonFocus) the steps ahead shrink to one dim line.
local function addNextLine(out, i)
  local nextRow = Q.upcoming(i, 1)[1]
  if nextRow then out[#out + 1] = { kind = "note", tone = "dim", gap = 4, text = "Then: " .. Q.label(nextRow.step) } end
end

-- Helping a party member (QuestParty.lua): a line saying whose step this is, and under the step
-- what they still need for its quest (their goals, synced from their Codex), else their other quests.
function ns.questHelpNote(out, name, row)
  local who = ns.partyName(name)
  if ns.partyHelpingRow(row) then
    out[#out + 1] = { kind = "note", tone = "head", raw = true, text = "Helping " .. who .. ": this is their step." }
  else
    out[#out + 1] = { kind = "note", tone = "warn", raw = true,
      text = "Helping " .. who .. ": their step isn't in your route. What they still need is listed below." }
  end
end

function ns.questHelpGoals(out, name, row)
  local who = ns.partyName(name)
  local quest = ns.partyHelpingRow(row) and row.step.quest
  local theirs = quest and ns.partyProgress(name, quest)
  if theirs then
    out[#out + 1] = { kind = "heading", raw = true, text = theirs.ready and (who .. " is ready to turn in") or (who .. " still needs") }
    if not theirs.ready and addGoals(out, theirs, nil, nil, false, true, 12) == 0 then
      out[#out + 1] = { kind = "note", tone = "dim", text = "No goals listed for this quest." }
    end
    return
  end
  local needs = ns.partyNeeds(name)
  if quest and Q.log(quest) == nil and #needs > 0 then
    out[#out + 1] = { kind = "note", tone = "dim", raw = true, text = who .. " doesn't have this step's quest in their log." }
  end
  local shown = 0
  for _, q in ipairs(needs) do
    if shown >= 3 then break end
    if not q.ready and q.open > 0 then
      if shown == 0 then out[#out + 1] = { kind = "heading", raw = true, text = who .. " still needs" } end
      shown = shown + 1
      out[#out + 1] = { kind = "quest", text = q.title }
      addGoals(out, q, nil, nil, true, true, 12)
    end
  end
end

-- Quests pinned in the Quests tab, with their open goals, then the party's steps.
local function addTracking(out)
  local shown
  for _, id in ipairs(Q.pins()) do
    local entry = Q.incomplete(id)
    if not shown then out[#out + 1] = { kind = "heading", text = "Tracking" }; shown = true end
    out[#out + 1] = { kind = "quest", text = entry.title or ("Quest " .. id) }
    addGoals(out, entry, nil, nil, true, true, 12)
  end
  -- one row per party member against your step; the heading says when everyone is on it, and a
  -- note names anyone 3 or more steps behind you
  local party = ns.partyRows()
  if #party > 0 then
    out[#out + 1] = { kind = "heading", text = ns.partyHeading(party) }
    -- at most two catch-up notes, so a full party of Codex players doesn't make the window tall
    for n, line in ipairs(ns.partyWaitLines(party)) do
      if n <= 2 then out[#out + 1] = { kind = "note", tone = "warn", text = line, raw = true } end
    end
    for _, r in ipairs(party) do
      out[#out + 1] = { kind = "party", text = r.text, where = r.where, status = r.status, name = r.name,
        helping = r.helping, full = r.text .. (r.goal and r.goal ~= "" and r.goal ~= r.label and ("\n" .. r.goal) or "") }
    end
  end
end

-- The window's body: pooled pieces stacked from the top by their real heights, so long lines
-- never overlap. Text pieces, headings (gold capitals with a rule to the right edge) and goal rows
-- (a box that turns into a tick, the goal, and its count on the right). `onDark`: the dialog art is
-- dark and needs light text; the flat parchment fallback needs ink.
local LEFT, WIDTH = 16, 318
local pool, live, makers = {}, {}, {}
local onDark, cursor = true, 0
local CHECK = "Interface\\RaidFrame\\ReadyCheck-Ready"
local INKS = {
  gold = { { 1, 0.82, 0 }, { 0.5, 0.33, 0 } },
  warn = { { 1, 0.6, 0.25 }, { 0.62, 0.27, 0.04 } },
  danger = { { 1, 0.45, 0.38 }, { 0.66, 0.1, 0.08 } },
  done = { { 0.5, 0.88, 0.42 }, { 0.12, 0.45, 0.12 } },
}

local function ink(name)
  if INKS[name] then return ns.rgba(INKS[name][onDark and 1 or 2]) end
  if name == "dim" then return ns.rgba(onDark and C.dim or C.inkSoft) end
  if name == "head" then return ns.rgba(onDark and C.gold or C.ink) end
  return ns.rgba(onDark and C.light or C.ink)
end

function makers.text(template)
  local fs = viewer:CreateFontString(nil, "OVERLAY", template)
  fs:SetJustifyH("LEFT")
  fs:SetWordWrap(true)
  return fs
end

function makers.head()
  local fs = viewer:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  fs:SetJustifyH("LEFT")
  return fs
end

function makers.rule() return viewer:CreateTexture(nil, "ARTWORK") end

-- An UP NEXT row: the step's icon, its label and, at the right, how far it is.
function makers.upnext()
  local r = CreateFrame("Frame", nil, viewer)
  r.icon = r:CreateTexture(nil, "OVERLAY")
  r.icon:SetPoint("TOPLEFT", 0, 0)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.name:SetPoint("TOPLEFT", 16, 0)
  r.dist = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.dist:SetJustifyH("RIGHT")
  r.dist:SetPoint("TOPRIGHT", 0, 0)
  return r
end

-- A PARTY row: a dot in the member's status colour, "Name (level): their step or goal" on one line
-- (cut with "..."), and at the right where they are against you ("same step", "2 behind", the other
-- guide, kept short). A click helps them (your step window follows their step) or stops helping.
function makers.party()
  local r = CreateFrame("Button", nil, viewer)
  r.dot = r:CreateTexture(nil, "OVERLAY")
  r.dot:SetSize(7, 7)
  r.dot:SetPoint("TOPLEFT", 2, -3)
  r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(false)
  r.name:SetPoint("TOPLEFT", 14, 0)
  r.where = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  r.where:SetJustifyH("RIGHT")
  r.where:SetWordWrap(false)
  r.where:SetPoint("TOPRIGHT", 0, 0)
  r:SetScript("OnClick", function(self)
    if not self.member then return end
    if self.helping then ns.partyStopHelp() else ns.partyHelp(self.member) end
  end)
  r:SetScript("OnEnter", A.showTip)
  r:SetScript("OnLeave", function() GameTooltip:Hide() end)
  return r
end

function makers.row(template)
  local r = CreateFrame("Frame", nil, viewer)
  r.edge = r:CreateTexture(nil, "ARTWORK")
  r.fill = r:CreateTexture(nil, "OVERLAY")
  r.tick = r:CreateTexture(nil, "OVERLAY")
  if not (A.hasFile(CHECK) and r.tick:SetTexture(CHECK) ~= false) then r.flatTick = true end
  r.name = r:CreateFontString(nil, "OVERLAY", template)
  r.name:SetJustifyH("LEFT")
  r.name:SetWordWrap(true)
  r.name:SetPoint("TOPLEFT", 16, 0)
  r.icon = r:CreateTexture(nil, "ARTWORK") -- an item to bring: its icon between the box and the name
  r.icon:SetPoint("TOPLEFT", 16, 1)
  r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  r.count = r:CreateFontString(nil, "OVERLAY", template)
  r.count:SetJustifyH("RIGHT")
  r.count:SetPoint("TOPRIGHT", 0, 0)
  -- the goal's bar under its text: a dark track and the share done
  r.track = r:CreateTexture(nil, "ARTWORK")
  r.bar = r:CreateTexture(nil, "OVERLAY")
  -- A rising count flashes the row gold for a moment.
  r.flash = r:CreateTexture(nil, "BACKGROUND")
  r.flash:SetPoint("TOPLEFT", -4, 2)
  r.flash:SetPoint("BOTTOMRIGHT", 4, -2)
  r.flash:SetColorTexture(1, 0.82, 0, 0.35)
  r.flash:SetAlpha(0)
  r.flash._isFlash = true
  if type(r.flash.CreateAnimationGroup) == "function" then
    r.flashAnim = r.flash:CreateAnimationGroup()
    local fade = r.flashAnim:CreateAnimation("Alpha")
    fade:SetFromAlpha(0.6)
    fade:SetToAlpha(0)
    fade:SetDuration(0.5)
  end
  return r
end

local function take(kind, template)
  local key = kind .. ":" .. (template or "")
  pool[key] = pool[key] or {}
  local piece = table.remove(pool[key])
  if not piece then
    piece = makers[kind](template)
    piece.codexPool = key
  end
  live[#live + 1] = piece
  piece:ClearAllPoints()
  piece:Show()
  return piece
end

local function releaseAll()
  for n = #live, 1, -1 do
    local piece = live[n]
    piece:Hide()
    table.insert(pool[piece.codexPool], piece)
    live[n] = nil
  end
end

-- `raw`: the text is already plain apart from player names, which keep their letters (an accented name).
local function putText(text, tone, template, indent, spacing, raw)
  indent = indent or 0
  local fs = take("text", template or "GameFontHighlightSmall")
  fs:SetWidth(WIDTH - indent)
  fs:SetPoint("TOPLEFT", LEFT + indent, -cursor)
  try(fs.SetSpacing, fs, spacing or 0)
  fs:SetText(raw and tostring(text or "") or Q.plain(text))
  fs:SetTextColor(ink(tone))
  cursor = cursor + (tonumber(fs:GetStringHeight()) or 12) + 3
end

local function putHeading(text)
  cursor = cursor + 6
  local fs = take("head")
  fs:SetPoint("TOPLEFT", LEFT, -cursor)
  fs:SetText(Q.plain(text):upper())
  fs:SetTextColor(ink("head"))
  local width = math.ceil(tonumber(try(fs.GetStringWidth, fs)) or 80)
  if width + 12 < WIDTH then
    local rule = take("rule")
    local r, g, b = ink("head")
    rule:SetColorTexture(r, g, b, 0.35)
    rule:SetPoint("TOPLEFT", LEFT + width + 6, -(cursor + 5))
    rule:SetSize(WIDTH - width - 6, 1)
  end
  cursor = cursor + 15
end

-- Goal counts drawn for the step on screen: a count that rose since the last draw flashes its row.
local seenCounts, newCounts, countsRow = {}, {}, nil
-- Goal bars: the current step kind's colour (set by the refresh), the loop's other quests in orange,
-- a finished goal green and full.
local goalColor
local LOOP_COLOR, DONE_COLOR, TRACK_COLOR = { 0.95, 0.65, 0.25 }, { 0.45, 0.85, 0.4 }, { 0.1, 0.13, 0.15, 0.9 }

local function putGoal(b)
  local small, indent = b.small, b.indent or 0
  local r = take("row", small and "GameFontHighlightSmall" or "GameFontHighlight")
  local width, line = WIDTH - indent, small and 12 or 14
  r:SetPoint("TOPLEFT", LEFT + indent, -cursor)
  r:SetWidth(width)
  r.count:SetText(b.count and (b.done and "done" or b.count) or "")
  r.count:SetShown(b.count ~= nil)
  local countWidth = b.count and math.ceil(tonumber(try(r.count.GetStringWidth, r.count)) or 30) + 8 or 0
  local pic = b.icon and (small and 14 or 18) or 0
  r.icon:SetShown(pic > 0)
  if pic > 0 then
    r.icon:SetSize(pic, pic)
    if r.icon:SetTexture(b.icon) == false then r.icon:SetTexture(ns.QUESTION_ICON) end
    line = pic
    pic = pic + 5
  end
  r.name:ClearAllPoints()
  r.name:SetPoint("TOPLEFT", 16 + pic, pic > 0 and -2 or 0)
  r.count:ClearAllPoints()
  r.count:SetPoint("TOPRIGHT", 0, pic > 0 and -2 or 0)
  r.name:SetWidth(width - 16 - pic - countWidth)
  r.name:SetText(Q.plain(b.text))
  r.name:SetTextColor(ink(b.done and "done" or (small and "dim" or "text")))
  r.count:SetTextColor(ink(b.done and "done" or (b.started and "gold" or "dim")))
  -- The box: an edge with the window's colour inside. Done: the ready-check tick in its place,
  -- or (no tick art) a green box with a green centre.
  local size = small and 7 or 9
  local top = -math.floor((line - size) / 2)
  local ticked = b.done and not r.flatTick
  r.edge:SetShown(not ticked)
  r.fill:SetShown(not ticked)
  r.edge:SetPoint("TOPLEFT", 2, top)
  r.edge:SetSize(size, size)
  r.edge:SetColorTexture(ink(b.done and "done" or "dim"))
  r.fill:SetPoint("TOPLEFT", 3, top - 1)
  r.fill:SetSize(size - 2, size - 2)
  if onDark then r.fill:SetColorTexture(0, 0, 0, 0.75) else r.fill:SetColorTexture(ns.rgba(C.parch)) end
  r.tick:SetShown(b.done)
  if ticked then
    local tick = size + 7
    local shift = math.floor((tick - size) / 2)
    r.tick:SetPoint("TOPLEFT", 2 - shift, top + shift)
    r.tick:SetSize(tick, tick)
  elseif b.done then
    r.tick:SetPoint("TOPLEFT", 4, top - 2)
    r.tick:SetSize(size - 4, size - 4)
    r.tick:SetColorTexture(ink("done"))
  end
  local have = type(b.count) == "string" and tonumber(b.count:match("^(%d+)"))
  if have then
    local before = seenCounts[b.text]
    if before and have > before and r.flashAnim then
      r.flashAnim:Stop()
      r.flashAnim:Play()
    end
    newCounts[b.text] = have
  end
  local height = math.max(line, tonumber(r.name:GetStringHeight()) or line)
  local need = not b.icon and type(b.count) == "string" and tonumber(b.count:match("/(%d+)$")) or nil -- an item needs no bar
  if b.icon then height = height + 4 end
  r.track:SetShown(need ~= nil)
  r.bar:SetShown(need ~= nil)
  if need then
    local barWidth = width - 16
    r.track:ClearAllPoints()
    r.track:SetPoint("TOPLEFT", 16, -(height + 1))
    r.track:SetSize(barWidth, 4)
    r.track:SetColorTexture(ns.rgba(TRACK_COLOR))
    local share = b.done and 1 or (need > 0 and math.min(1, (have or 0) / need) or 0)
    local color = b.done and DONE_COLOR or (small and LOOP_COLOR or goalColor or C.accent)
    r.bar:ClearAllPoints()
    r.bar:SetPoint("TOPLEFT", r.track, "TOPLEFT", 0, 0)
    r.bar:SetSize(math.max(0.01, barWidth * share), 4)
    r.bar:SetColorTexture(color[1], color[2], color[3], 1)
    if A.kit() then
      -- a groove with its fill lit along the top
      if not r.groove then
        r.groove, r.shine = A.newSlice(r, "ARTWORK", 1), A.newSlice(r, "OVERLAY", 1)
        r.groove:SetPiece("track"); r.shine:SetPiece("fill")
      end
      r.groove:Place(r, 15, height, barWidth + 2, 7)
      r.shine:Place(r, 15, height, math.max(7, (barWidth + 2) * share), 7)
      r.shine:SetColor(color)
      r.track:SetAlpha(0); r.bar:SetAlpha(0)
      height = height + 2
    else r.track:SetAlpha(1); r.bar:SetAlpha(1) end
    height = height + 6
  end
  if r.groove then
    local on = need ~= nil and A.kit() ~= nil
    r.groove:SetShown(on)
    r.shine:SetShown(on and (b.done or (have or 0) > 0))
  end
  r:SetHeight(height)
  cursor = cursor + height + (small and 1 or 2)
end

-- How far an up-next step is: "N yd" on your map, its zone's name on another, else nothing.
local nextRows = {} -- the up-next rows drawn now, for the tick to update their distances
local compactStep -- compact mode: the step whose distance the title row shows (the tick updates it)
local function nextDistance(step)
  local spot = step and Q.waypoint(step)
  if not (spot and spot.map) then return "" end
  local map, x, y = Q.position()
  if spot.map == map then
    local _, yards = Q.vector(spot, map, x, y)
    return yards and (math.floor(yards + 0.5) .. " yd") or ""
  end
  local near = Q.nearOtherMap(spot, map, x, y)
  if near then return math.floor(near + 0.5) .. " yd" end
  local info = try(C_Map and C_Map.GetMapInfo, spot.map)
  return type(info) == "table" and type(info.name) == "string" and Q.plain(info.name) or ""
end

function ns.questNextDistances()
  for _, r in ipairs(nextRows) do
    if r:IsShown() and r.step and not r.trip then r.dist:SetText(nextDistance(r.step)) end
  end
  if viewer and viewer:IsShown() then ns.questTripTick(nextRows) end
  if compactStep and levels and viewer and viewer:IsShown() then levels:SetText(nextDistance(compactStep)) end
end

local function putNext(b)
  local r = take("upnext")
  r.trip = b.trip
  try(r.name.SetWordWrap, r.name, b.trip ~= nil)
  r:SetPoint("TOPLEFT", LEFT, -cursor)
  r:SetSize(WIDTH, 13)
  ns.questMap.paintIcon(r.icon, b.step, 12, 6)
  r.step = b.step
  r.dist:SetText(b.trip and b.time or nextDistance(b.step))
  r.dist:SetTextColor(ink(b.trip == 1 and "text" or "dim"))
  local distWidth = math.ceil(tonumber(try(r.dist.GetStringWidth, r.dist)) or 40) + 8
  r.name:SetWidth(WIDTH - 16 - distWidth)
  r.name:SetText(Q.plain(b.text))
  r.name:SetTextColor(ink(b.trip == 1 and "text" or "dim"))
  nextRows[#nextRows + 1] = r
  if b.trip then
    r:SetHeight(math.max(13, tonumber(r.name:GetStringHeight()) or 13))
    cursor = cursor + r:GetHeight() + 2
    return
  end
  cursor = cursor + 14
end

-- Keep the viewer's rendering helpers scoped within Lua 5.1's chunk-local limit.
do
local GUIDE_ROW_H, GUIDE_LIST_H = 34, 170
local GUIDE_STATUS = { done = "Done", skipped = "Skipped", deferred = "Earlier", blocked = "Blocked" }

local function makeGuideList()
  local list = CreateFrame("ScrollFrame", nil, viewer, "UIPanelScrollFrameTemplate")
  list:SetSize(WIDTH - 24, GUIDE_LIST_H)
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(self, delta)
    if try(IsControlKeyDown) then viewer:GetScript("OnMouseWheel")(viewer, delta); return end
    local y = self:GetVerticalScroll() - delta * GUIDE_ROW_H * 3
    self:SetVerticalScroll(math.max(0, math.min(y, self:GetVerticalScrollRange())))
  end)
  ns.skinSupport.scrollBar(list)
  local body = CreateFrame("Frame", nil, list)
  body:SetSize(WIDTH - 24, 1)
  list:SetScrollChild(body)
  list.body, list.buttons = body, {}
  for i = 1, GUIDE_LIST_H / GUIDE_ROW_H + 1 do
    local b = CreateFrame("Button", nil, body)
    b:SetSize(WIDTH - 24, GUIDE_ROW_H)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    b.bg = bg
    b.rule = b:CreateTexture(nil, "ARTWORK")
    b.rule:SetPoint("BOTTOMLEFT")
    b.rule:SetPoint("BOTTOMRIGHT")
    b.rule:SetHeight(1)
    b.mark = b:CreateTexture(nil, "ARTWORK")
    b.mark:SetPoint("TOPLEFT")
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetWidth(3)
    local hover = b:CreateTexture(nil, "HIGHLIGHT")
    hover:SetAllPoints()
    hover:SetColorTexture(1, 1, 1, 0.08)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(14, 14)
    b.icon:SetPoint("LEFT", 5, 0)
    local function label(x, y, w)
      local s = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      s:SetPoint("TOPLEFT", x, -y)
      s:SetWidth(w)
      s:SetJustifyH("LEFT")
      s:SetWordWrap(false)
      return s
    end
    b.action = label(26, 10, 64)
    b.name = label(93, 3, WIDTH - 123)
    b.status = label(93, 17, WIDTH - 123)
    b:SetScript("OnClick", function(self)
      if not self.row then return end
      Q.jump(self.row.section, self.row)
      ns.questRefresh()
    end)
    b:SetScript("OnEnter", A.showTip)
    b:SetScript("OnLeave", A.hideTip)
    list.buttons[i] = b
  end
  function list:DrawRows()
    local first = math.floor(self:GetVerticalScroll() / GUIDE_ROW_H) + 1
    local current, active = Q.current(), Q.routeRow()
    for i, button in ipairs(self.buttons) do
      local n = first + i - 1
      local row = self.rows and self.rows[n]
      button.row = row
      button:SetShown(row ~= nil)
      if row then
        local step = row.step
        local style = ns.questKindStyle(ns.questStepKind(step), step)
        local selected = row == current
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -(n - 1) * GUIDE_ROW_H)
        ns.questMap.paintIcon(button.icon, step, 14, 7)
        button.codexLabel = Q.plain(step.name or Q.label(step))
        button.name:SetText(button.codexLabel)
        button.action:SetText(style.label)
        button.tipTitle = button.codexLabel
        button.tipText = step.quest and Q.questStatus(row) or GUIDE_STATUS[row.state] or "To do"
        button.status:SetText(button.tipText)
        button.bg:SetColorTexture(ns.rgba(selected and ns.C.btnOn or n % 2 == 0 and ns.C.panel or ns.C.btnOff))
        button.rule:SetColorTexture(ns.rgba(ns.C.edgeSoft))
        button.mark:SetColorTexture(ns.rgba(ns.C.gold))
        button.mark:SetShown(row == active)
        button.name:SetTextColor(ns.rgba(ns.C.light))
        button.status:SetTextColor(ns.rgba(selected and ns.C.light or ns.C.dim))
        button.action:SetTextColor(ns.rgba(style.color))
      end
    end
  end
  list:HookScript("OnVerticalScroll", function(self) self:DrawRows() end)
  viewer.guideList = list
  return list
end

local function drawGuideList(section, row, compact)
  local toggle, list = viewer.guideListToggle, viewer.guideList
  if list and list.section and list.section ~= section then
    viewer.guideListOpen, list.section = nil, nil
  end
  if viewer.guideListResume then viewer.guideListResume:Hide() end
  if section.category ~= "special" or compact then
    if toggle then toggle:Hide() end
    if list then list:Hide() end
    if section.category ~= "special" then viewer.guideListOpen = nil end
    return
  end
  if not toggle then
    toggle = A.button(viewer, 150, 22)
    toggle:SetScript("OnClick", function()
      viewer.guideListOpen = not viewer.guideListOpen
      ns.questRefresh()
    end)
    viewer.guideListToggle = toggle
    local resume = A.button(viewer, 150, 22)
    resume:SetLabel("Back to current step")
    resume.codexLabel = "Back to current step"
    resume:SetScript("OnClick", function()
      if viewer.guideList then viewer.guideList:Hide() end -- reset the scroll to the active step
      Q.leaveReview()
      ns.questRefresh()
    end)
    resume:Hide()
    viewer.guideListResume = resume
  end
  local open = viewer.guideListOpen
  toggle.codexLabel = open and "Hide guide steps" or "Show guide steps"
  toggle:SetLabel(toggle.codexLabel)
  toggle:ClearAllPoints()
  toggle:SetPoint("TOPLEFT", viewer, "TOPLEFT", LEFT, -cursor)
  toggle:Show()
  local active = Q.routeRow()
  if row and active and active ~= row then
    local resume = viewer.guideListResume
    resume:ClearAllPoints()
    resume:SetPoint("TOPLEFT", viewer, "TOPLEFT", LEFT + 162, -cursor)
    resume:Show()
  end
  cursor = cursor + 28
  if not open then
    if list then list:Hide() end
    return
  end
  list = list or makeGuideList()
  local rows, selected = {}, 1
  for _, candidate in ipairs(Q.rows()) do
    if candidate.section == section and candidate.state ~= "filtered" then
      rows[#rows + 1] = candidate
      if candidate == row then selected = #rows end
    end
  end
  local offset = list:IsShown() and list.section == section and list:GetVerticalScroll() or (selected - 1) * GUIDE_ROW_H
  list.section, list.rows = section, rows
  local height = math.max(GUIDE_ROW_H, math.min(#rows * GUIDE_ROW_H, GUIDE_LIST_H))
  list:ClearAllPoints()
  list:SetPoint("TOPLEFT", viewer, "TOPLEFT", LEFT, -cursor)
  list:SetHeight(height)
  list.body:SetHeight(math.max(1, #rows * GUIDE_ROW_H))
  list:Show()
  if list.UpdateScrollChildRect then list:UpdateScrollChildRect() end
  list:SetVerticalScroll(math.min(offset, list:GetVerticalScrollRange()))
  list:DrawRows()
  cursor = cursor + height + 4
end

-- Party rows: green on your step, orange behind you (wait for them), the theme's accent ahead,
-- dim in another guide or with no step shared.
local function putParty(b)
  local r = take("party")
  r:SetPoint("TOPLEFT", LEFT, -cursor)
  r:SetWidth(WIDTH)
  r.member, r.helping = b.name, b.helping
  local where = Q.plain(b.where or "")
  if b.helping then where = "helping" end
  r.where:SetWidth(0)
  r.where:SetText(where)
  local tone = b.status == "same" and "done" or b.status == "behind" and "warn" or nil
  local cr, cg, cb = ink(tone or "dim")
  if b.status == "ahead" or b.helping then cr, cg, cb = ns.rgba(C.accent) end
  r.dot:SetColorTexture(cr, cg, cb, 1)
  r.where:SetTextColor(cr, cg, cb)
  -- the "where" column never takes more than 110 px, so a long guide name can't squeeze the row
  local whereWidth = math.min(110, math.ceil(tonumber(try(r.where.GetStringWidth, r.where)) or 60))
  r.where:SetWidth(whereWidth)
  r.name:SetWidth(WIDTH - 14 - whereWidth - 8)
  r.name:SetText(b.text or "") -- plain already, apart from the member's name (QuestParty.lua)
  r.name:SetTextColor(ink((b.status == "other" or b.status == "none" or b.status == "offline") and "dim" or "text"))
  r:SetHeight(13)
  local who = b.name and ns.partyName(b.name) or "them"
  r.codexLabel = b.name and ((b.helping and "Stop helping " or "Help ") .. ns.partyName(b.name)) or nil
  r.tipTitle = Q.plain(b.full or b.text or "")
  r.tipText = b.helping and ("Click to stop helping " .. who .. " and go back to your own step.")
    or ("Click to help " .. who .. ": your step window follows their step and shows what they still need.")
  cursor = cursor + 15
end

local function draw(blocks)
  nextRows = {}
  local last
  for _, b in ipairs(blocks) do
    if b.gap then cursor = cursor + b.gap end
    if b.kind == "goal" and last and last ~= "goal" and last ~= "quest" then cursor = cursor + 3 end
    if b.kind == "goal" then putGoal(b)
    elseif b.kind == "heading" then putHeading(b.text)
    elseif b.kind == "quest" then putText(b.text, "text", "GameFontHighlightSmall", 0)
    elseif b.kind == "text" then putText(b.text, "text", nil, 0, 2)
    elseif b.kind == "tactic" then
      putText(b.name, "head", "GameFontNormal", 0)
      putText(b.text, "text", nil, 8, 2)
      cursor = cursor + 4
    elseif b.kind == "note" then putText(b.text, b.tone, nil, nil, nil, b.raw)
    elseif b.kind == "danger" then cursor = cursor + 3; putText(b.text, "danger")
    elseif b.kind == "upnext" then putNext(b)
    elseif b.kind == "party" then putParty(b)
    elseif b.kind ~= "chain" then putText(b.text, "text") end
    last = b.kind
  end
end

-- Boss tactics in chat: the boss's plan, then each mechanic, one message each, plain ASCII cut at
-- a sentence (or word) to fit the 255-byte limit. "Rhahk'Zor tactics: ..." then "- Slam: ...".
local CHAT_LIMIT = 250

local function chatPieces(text, out)
  text = Q.plain(text):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  while #text > CHAT_LIMIT do
    local cut = text:sub(1, CHAT_LIMIT):match("^(.*[%.!?;:]) ") or text:sub(1, CHAT_LIMIT):match("^(.*) ") or text:sub(1, CHAT_LIMIT)
    out[#out + 1] = cut
    text = text:sub(#cut + 1):gsub("^ ", "")
  end
  if text ~= "" then out[#out + 1] = text end
end

function ns.bossChatLines(step)
  local lines = {}
  if not (step and step.type == "boss") then return lines end
  local name = Q.plain(step.name):gsub(" %(.*%)$", "")
  chatPieces(name .. " tactics: " .. Q.plain(step.text or ""), lines)
  for _, ability in ipairs(step.abilities or {}) do chatPieces("- " .. ability[1] .. ": " .. ability[2], lines) end
  for _, key in ipairs(Q.ROLE_ORDER) do
    local text = type(step.roles) == "table" and step.roles[key]
    if text then chatPieces("- " .. Q.ROLE_LABELS[key] .. ": " .. text, lines) end
  end
  if step.where then chatPieces("- Where: " .. step.where, lines) end
  return lines
end

-- Where Post tactics sends: the instance group, the raid, the party, else nil (solo).
local function groupChannel()
  local instance = LE_PARTY_CATEGORY_INSTANCE and try(IsInGroup, LE_PARTY_CATEGORY_INSTANCE)
  if instance and not (LE_PARTY_CATEGORY_HOME and try(IsInGroup, LE_PARTY_CATEGORY_HOME)) then return "INSTANCE_CHAT", "instance" end
  if try(IsInRaid) then return "RAID", "raid" end
  if try(IsInGroup) then return "PARTY", "party" end
end

local function shownBoss(step)
  if step then return step end
  local row = Q.current()
  return row and row.step.type == "boss" and row.step or nil
end

-- Post (no name: the group's chat, or your own chat window when solo) or whisper (name) the
-- tactics. Returns ok, why (for the whisper box). Only ever from a click.
function ns.postBossTactics(step, whisperTo)
  step = shownBoss(step)
  if not step then ns.sayAs("quests", "there is no boss step to share."); return false, "No boss step to share." end
  local lines = ns.bossChatLines(step)
  local boss = Q.plain(step.name):gsub(" %(.*%)$", "")
  if whisperTo ~= nil then
    local name = tostring(whisperTo):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" or name:find("[%s,;]") then return false, "Type one player's name." end
    ns.db().tacticsWhisper = name
    for _, line in ipairs(lines) do try(SendChatMessage, line, "WHISPER", nil, name) end
    ns.sayAs("quests", Q.plain("whispered the " .. boss .. " tactics to ") .. name .. ".")
    return true
  end
  local channel = groupChannel()
  if not channel then
    ns.sayAs("quests", "you're not in a group, so the " .. boss .. " tactics are only shown here:")
    for _, line in ipairs(lines) do ns.sayAs("quests", line) end
    return true
  end
  for _, line in ipairs(lines) do try(SendChatMessage, line, channel) end
  return true
end

-- Whisper tactics: a box for the player's name, filled with your friendly player target or the
-- name you whispered last.
function ns.askBossWhisper(step)
  step = shownBoss(step)
  if not step then ns.sayAs("quests", "there is no boss step to share."); return end
  local default = ns.db().tacticsWhisper or ""
  if try(UnitIsPlayer, "target") and try(UnitIsFriend, "player", "target") and not try(UnitIsUnit, "target", "player") then
    default = try(UnitName, "target") or default
  end
  ns.showMacroCopy({ copyTitle = "Whisper the " .. Q.plain(step.name):gsub(" %(.*%)$", "") .. " tactics",
    body = default, paste = true, singleLine = true, acceptLabel = "Whisper",
    help = "Type the name of the player to whisper. Only they get the tactics; your party chat stays quiet.",
    onAccept = function(text) return ns.postBossTactics(step, text) end })
end

-- The two share buttons sit under a boss card's tactics; other steps hide them.
local function placeShareButtons(step)
  local party, whisper = viewer.shareParty, viewer.shareWhisper
  party:SetShown(step and true or false)
  whisper:SetShown(step and true or false)
  if not step then return end
  local _, kind = groupChannel()
  party:SetLabel(kind == "raid" and "Post to raid" or kind == "instance" and "Post to group" or kind and "Post to party"
    or "Show in my chat")
  party.codexLabel = "Post tactics"
  whisper.codexLabel = "Whisper tactics"
  cursor = cursor + 6
  party:ClearAllPoints()
  party:SetPoint("TOPLEFT", LEFT, -cursor)
  whisper:ClearAllPoints()
  whisper:SetPoint("TOPLEFT", LEFT + 162, -cursor)
  cursor = cursor + 26
end

-- The bar's fill slides from where it is to the new share over 0.5 s, easing out.
local function slideBar(self)
  local t = math.min(1, (GetTime() - self.t0) / 0.5)
  self.width = self.from + (self.to - self.from) * (1 - (1 - t) ^ 3)
  self.fill:SetWidth(math.max(0.01, self.width))
  self.fill:SetShown(self.width >= 1)
  if t >= 1 then self:SetScript("OnUpdate", nil) end
end

local function paintBar(row)
  local passed, total = 0, 0
  if row and not ns.db().noStepBar then passed, total = Q.stepProgress(row.section) end
  if total == 0 then bar:Hide(); return false end
  bar:ClearAllPoints()
  bar:SetPoint("TOPLEFT", LEFT, -cursor)
  bar.edge:SetColorTexture(ns.rgba(onDark and C.edge or C.inkSoft))
  if bar.fillArt then bar.fill:SetVertexColor(ns.rgba(C.accent)) else bar.fill:SetColorTexture(ns.rgba(C.accent)) end
  bar.pct:SetText(math.floor(passed * 100 / total) .. "%")
  bar.pct:SetTextColor(ink("dim"))
  local target = BAR_TRACK * passed / total
  if bar.to == nil or not bar:IsShown() then
    bar.from, bar.to, bar.width = target, target, target
    bar.fill:SetWidth(math.max(0.01, target))
    bar.fill:SetShown(target >= 1)
  elseif math.abs(target - bar.to) >= 0.5 then
    bar.from, bar.to, bar.t0 = bar.width or bar.to, target, GetTime()
    bar:SetScript("OnUpdate", slideBar)
  end
  bar:Show()
  return true
end

-- One redraw for a burst of group events (roster and role changes come together: each redraw
-- was ~7 ms, 2026-12-10). tests/run.py sets 0 (at once).
Q.REFRESH_SOON = 0.2
local refreshQueued = false
function ns.questRefreshSoon()
  if (tonumber(Q.REFRESH_SOON) or 0) <= 0 then ns.questRefresh(); return end
  if refreshQueued then return end
  refreshQueued = true
  ns.after(Q.REFRESH_SOON, function()
    refreshQueued = false
    ns.questRefresh()
  end)
end

function ns.questRefresh()
  if Q.busy() then return end -- the route is being planned in slices: its end redraws
  local row, i, suggestion, sec
  if Q.guideEnabled() then
    row, i = Q.current()
    suggestion = Q.suggestions()[1]
    sec = row and row.section or select(5, Q.rows())
    completionSound(row)
  end
  if not dismissed and sec then
    painting = true
    if not viewer then makeViewer() end
    place()
    if theme ~= ns.themeVersion then
      -- Nothing of the panel is drawn behind the 284 px title plate on the 350 px window (it showed
      -- through the plate whenever the window faded).
      local backdrop = A.backdrop(viewer, "dialog", C.parch, C.edge, { rim = 44, body = 52, depth = 13 })
      -- the external UI theme: its panel on a backing frame (never on the window, skin adapter)
      local skinned = ns.skinSupport.backing(viewer, "Panel")
      flatBackground:SetColorTexture(ns.rgba(C.parch))
      flatBackground:SetShown(not backdrop and not skinned)
      -- Ink only on the flat parchment; the dialog art and external UI's panel are dark: light text.
      onDark = (backdrop or skinned) and true or false
      viewer.glowEdge(C.eui and C.accent or { 1, 0.82, 0.25 })
      title:SetTextColor(ns.rgba(C.gold))
      for _, b in ipairs(viewer.buttons) do b:Repaint() end
      nextButton:Repaint()
      viewer.markBoss:Repaint()
      viewer.shareParty:Repaint()
      viewer.shareWhisper:Repaint()
      suggestionButton:Repaint()
      viewer.portrait:Repaint()
      theme = ns.themeVersion
    end
    fitHeader(not sec.pack and sec.title:match("^([^:]+):") or sec.title)
    local isBossStep = row and row.step.type == "boss"
    local focus = row and Q.dungeonFocus(row) or false
    local bossTally
    if isBossStep then
      local down, total = Q.bossProgress(sec)
      if total > 0 then bossTally = down .. "/" .. total .. " bosses" end
    end
    levels:SetText(bossTally or "Levels " .. sec.levels[1] .. "-" .. sec.levels[2])
    title:SetWidth(318 - math.ceil(tonumber(try(levels.GetStringWidth, levels)) or 70) - 10)
    local run, runCount
    if not focus then run, runCount = Q.readyRun() end
    local blocks = {}
    local hasIcon = row and ns.questMap.setIcon(viewer.titleIcon, row.step, 16)
    -- The step's kind colours the band behind the chip and title.
    local kind = row and ns.questStepKind(row.step)
    local style = kind and ns.questKindStyle(kind, row.step)
    goalColor = style and style.color or nil
    local compact = ns.db().questCompact and true or false
    local cb = viewer.compactButton
    cb.codexLabel = compact and "Expand" or "Compact"
    cb.tipTitle = compact and "Expand" or "Compact"
    local fold = compact and A.FILES.plusUp or A.FILES.minusUp
    if cb.codexStud then cb:SetArt(compact and "plusUp" or "minusUp")
    elseif cb.icon and A.hasFile(fold) then cb.icon:SetTexture(fold)
    elseif cb.label then cb.label:SetText(compact and "+" or "-") end
    local portrait = viewer.portrait:ShowFor(not compact and row and row.step or nil, kind)
    viewer.titleIcon:SetShown(hasIcon and not portrait or false)
    local x = portrait and 64 or (hasIcon and 36 or 16)
    viewer.statusBand:SetShown(style ~= nil)
    viewer.statusRule:SetShown(style ~= nil)
    viewer.chip:SetShown(style ~= nil)
    if style then
      local r, g, b = style.color[1], style.color[2], style.color[3]
      viewer.statusBand:SetPoint("TOPLEFT", x - 3, -24)
      ns.fade(viewer.statusBand, "HORIZONTAL", r, g, b, 0.22, 0)
      ns.fade(viewer.statusRule, "HORIZONTAL", r, g, b, 0.55, 0)
      viewer.chip.plate:SetColorTexture(r * 0.3, g * 0.3, b * 0.3, 0.9)
      if viewer.chip.skin then
        viewer.chip.plate:SetAlpha(0)
        viewer.chip.skin:SetColor({ r, g, b, 0.95 })
      end
      viewer.chip.text:SetText(style.label)
      viewer.chip.text:SetTextColor(r + (1 - r) * 0.5, g + (1 - g) * 0.5, b + (1 - b) * 0.5)
      local chipWidth = math.ceil(tonumber(try(viewer.chip.text.GetStringWidth, viewer.chip.text)) or 36) + 10
      viewer.chip:SetSize(chipWidth, 14)
      viewer.chip:ClearAllPoints()
      viewer.chip:SetPoint("TOPLEFT", x, -28)
      x = x + chipWidth + 6
    end
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", x, -28)
    title:SetWidth(334 - x - math.ceil(tonumber(try(levels.GetStringWidth, levels)) or 70) - 10)
    if row ~= countsRow then seenCounts, countsRow = {}, row end
    newCounts = {}
    if row then
      -- the chip says what to do, the title names it (a quest, a flight point); a step without a name
      -- takes the first sentence of its text; the full label stays the title's codexLabel
      local s = row.step
      local label = Q.label(s)
      local name = not (s.type == "hearth" and s.bind) and (s.name or s.flight) or nil
      if not name and s.type == "train" then name = Q.trainTitle(s) end
      if not name and type(s.text) == "string" and not (s.type == "hearth" and s.bind) then
        local text = Q.plain(s.text)
        name = text:match("^(.-[%.!?])%s") or text
        if #name > 70 then
          -- cut at a word, not inside one ("north-ea...")
          local cut = name:sub(1, 68):match("^(.*%S)%s+%S*$") or name:sub(1, 67)
          name = cut:gsub("[%s,;:%-]+$", "") .. "..."
        end
        if name == "" then name = nil end
      end
      title:SetText(Q.plain(name or label))
      title.codexLabel = Q.plain(label)
      if style then
        -- on the light parchment (no dialog art) a darker shade keeps the title readable
        local shade = onDark and 1 or 0.55
        title:SetTextColor(style.color[1] * shade, style.color[2] * shade, style.color[3] * shade)
      end
      -- Keep the current instructions first; a ready run has a short footer reminder.
      local helped = ns.partyHelping()
      local looking, lookNote = Q.lookingAt()
      if helped then ns.questHelpNote(blocks, helped, row)
      elseif looking and lookNote then blocks[#blocks + 1] = { kind = "note", tone = "head", text = lookNote } end
      for _, b in ipairs(Q.detailBlocks(row.step, row.requiredFor, true, focus)) do blocks[#blocks + 1] = b end
      if helped then ns.questHelpGoals(blocks, helped, row) end
      local behind = not (helped or looking) and Q.levelsBehind(row)
      if behind then
        blocks[#blocks + 1] = { kind = "note", tone = "warn", text = "You're " .. behind .. " levels below this chapter. If it's too hard, Quests > Guides > Your level lists side chapters and dungeons that fit you now." }
      end
      if run then
        blocks[#blocks + 1] = { kind = "note", tone = "dim", text = "Dungeon quests ready - find a group when you want to run. Use the dungeon icon below." }
      end
      if not (focus or compact or isBossStep) then ns.questTripBlocks(blocks, row) end
      if focus then addNextLine(blocks, i)
      elseif not isBossStep and not (sec.category == "special" and viewer.guideListOpen) then addPreview(blocks, row, i) end
    else
      title.codexLabel = nil
      title:SetTextColor(ns.rgba(C.gold))
      title:SetText(sec.side and "End of this guide" or sec.alternate and "End of the alternate route" or "End of the leveling guide")
      blocks[1] = { kind = "text", text = suggestion and "Try the suggested section below, or open Quests to choose another."
        or not sec.side and (UnitLevel("player") or 60) < 60
          and "Nothing left here for your level. Quests > Guides > Your level lists side chapters and dungeons, and Quests > Quest log lists the quests you missed."
        or "Open Quests to revisit a section or check for missed quests." }
    end
    if not focus then addTracking(blocks) end
    compactStep = nil
    if compact then
      -- compact: at the right of the title, the first unfinished goal's count, else how far the step
      -- is (kept live by the tick); the title is sized after it, so a long zone name can't overlap
      local right = bossTally or ""
      if not bossTally then
        for _, b in ipairs(blocks) do
          if b.kind == "goal" and b.count and not b.done and not b.small then right = b.count; break end
        end
      end
      if right == "" and row then
        right = nextDistance(row.step)
        compactStep = row.step
      end
      levels:SetText(right)
      title:SetWidth(334 - x - math.ceil(tonumber(try(levels.GetStringWidth, levels)) or 0) - 10)
    end
    releaseAll()
    cursor = 28 + math.max(14, title:GetStringHeight()) + 2
    if style then viewer.statusBand:SetHeight(cursor - 24) end
    local xpX, xpY = LEFT, nil
    if portrait then xpX, xpY = 64, cursor end
    -- a turn-in's XP, when the game says how much (the quest must be in your log)
    local xp = not compact and row and kind == "turnin" and row.step.quest and Q.log(row.step.quest)
      and tonumber((try(GetQuestLogRewardXP, Q.realQuest and Q.realQuest(row.step.quest) or row.step.quest))) or 0
    viewer.xp:SetShown(xp > 0)
    if xp > 0 then
      viewer.xp.text:SetText("+" .. ns.thousands(xp) .. " XP")
      viewer.xp:SetSize(math.ceil(tonumber(try(viewer.xp.text.GetStringWidth, viewer.xp.text)) or 50) + 10, 14)
      local cur, max = tonumber((try(UnitXP, "player"))), tonumber((try(UnitXPMax, "player")))
      local levelsUp = cur and max and max > 0 and cur + xp >= max and (UnitLevel("player") or 1) < 60
      viewer.xp.note:SetText(levelsUp and "levels you up" or "")
      viewer.xp:ClearAllPoints()
      viewer.xp:SetPoint("TOPLEFT", xpX, -(xpY or cursor))
      if not xpY then cursor = cursor + 17 end
    end
    -- the detail starts below the portrait
    if portrait then cursor = math.max(cursor, 74) end
    if not compact then
      -- A story chain's place sits right under the step's name.
      for _, b in ipairs(blocks) do
        if b.kind == "chain" then putText(b.text, "dim") end
      end
    end
    cursor = cursor + 3
    if paintBar(not isBossStep and row) then cursor = cursor + 12 end
    drawGuideList(sec, row, compact)
    if not compact or isBossStep then
      draw(blocks)
    else
      nextRows = {}
      -- compact: the party in one line ("Party: all on this step", "Party: Ann same step, Bo 4 behind")
      local partyLine = ns.partySummary()
      if partyLine and not focus then putText(partyLine, "dim", nil, nil, nil, true) end
    end
    placeShareButtons(isBossStep and row.step)
    seenCounts = newCounts
    nextButton:SetShown(row ~= nil)
    local choosing = row and row.step.type == "plan"
    local eliteAsk = row and row.step.type == "elite"
    local boss = isBossStep and row.step == Q.autoStep()
    local skipBoss = boss and Q.bossSkipLabel(row.step)
    nextButton.codexLabel = skipBoss or (choosing or eliteAsk) and "Skip" or boss and "Mark defeated" or "Next"
    nextButton:SetLabel(choosing and "Skip run" or (nextButton.codexLabel == "Next" and (ns.partyHelping() and "My step" or "Next step")
      or nextButton.codexLabel), true)
    local find = ns.services and not ns.db().noServiceButton
    viewer.findButton:SetShown(find and true or false)
    if find then ns.services.paintButton(viewer.findButton) end
    -- The dungeon button stays while a dungeon fits your level: lit when a run is ready, dim otherwise.
    local options = not run and not focus and Q.dungeonOptions() or nil
    viewer.spareRun = options and options[1] and options[1].section or nil
    local dungeonShown = run ~= nil or viewer.spareRun ~= nil
    runButton:SetShown(dungeonShown)
    runButton:ClearAllPoints()
    runButton:SetPoint("BOTTOMLEFT", find and 238 or 270, 12)
    if runButton.icon then
      try(runButton.icon.SetDesaturated, runButton.icon, run == nil)
      runButton.icon:SetAlpha(run and 1 or 0.6)
    end
    if not run and viewer.spareRun then
      runButton.codexLabel = "Dungeons at your level"
      runButton.tipTitle = "Dungeons at your level"
    end
    local buttonWidth = 254 - (dungeonShown and 32 or 0) - (find and 32 or 0)
    nextButton:SetWidth(skipBoss and buttonWidth - 114 or buttonWidth)
    viewer.markBoss:SetShown(skipBoss ~= nil and skipBoss ~= false)
    if run then
      runButton.codexLabel = "Run " .. run.title
      runButton.tipTitle = "Find a group for " .. Q.plain(run.title)
    end
    local returnToRoute = sec.side
    if run and not announced[run.id] then
      announced[run.id] = true
      ns.sayAs("quests", Q.plain(run.title .. ": " .. ns.questCount(runCount) .. " in your log. Find a group, then use Run "
        .. run.title .. " in the step window for the checklist (right-click it for another run)."))
    end
    local related = Q.relatedGuide()
    local setup = ns.questSetupDue()
    local helped = ns.partyHelping()
    local bringBack = not helped and Q.skippedByYou(row)
    local looking = not helped and Q.lookingAt() ~= nil
    local away = not helped and Q.awayGiver(row)
    local repSkip = not helped and Q.repSkip(row)
    local offer = helped or bringBack or eliteAsk or choosing or looking or returnToRoute or away or repSkip or suggestion or related or setup
    suggestionButton:SetShown(offer ~= nil and offer ~= false)
    if offer then
      suggestionButton.codexLabel = helped and ("Stop helping " .. ns.partyName(helped)) or bringBack and "Do this step" or eliteAsk and "Take it" or choosing and ("Plan " .. row.step.name)
        or looking and "Back to my step" or away and ("Skip " .. away) or repSkip or returnToRoute and (Q.guidanceMode() == "prep" and "Stop step guide" or "Return to leveling")
        or suggestion and ("Try " .. suggestion.title) or related and ("Plan " .. related.title) or "Set up the guide"
      suggestionButton:SetLabel(suggestionButton.codexLabel)
    end
    local height = cursor + (offer and 68 or 42)
    viewer:SetHeight(compact and height or math.max(140, height))
    applyComfort()
    ns.skinSupport.fonts(viewer) -- the theme's fonts, for rows made this time too (each string once)
    viewer:Show()
    painting = false
    if ns.gamepad then ns.gamepad.refresh(viewer) end
  elseif viewer and viewer:IsShown() then
    painting = true
    viewer:Hide()
    painting = false
  end
  paintArrow()
  updateItemButton()
  updateMapPin()
  ns.questMap.refresh()
  updateQuestWatch()
  if Q.guideEnabled() then ns.partyStepChanged() end
  ns.refreshQuestTab()
  ns.refreshTab("prep")
end
end

-- Quests tab > Report this step: what the guide sees, in the copy box, for a bug report.
function ns.reportQuestStep()
  local row, i = Q.current()
  local lines = {}
  local function add(key, value) lines[#lines + 1] = key .. ": " .. Q.plain(tostring(value)) end
  local version = try(C_AddOns and C_AddOns.GetAddOnMetadata, "LevelingCodex", "Version")
    or try(GetAddOnMetadata, "LevelingCodex", "Version")
  add("Leveling Codex", version or "unknown version")
  local _, race = try(UnitRace, "player")
  local _, class = UnitClass("player")
  add("Character", tostring(race) .. " " .. tostring(class) .. ", level " .. tostring(UnitLevel("player")))
  local map, x, y = Q.position()
  add("Position", map and (map .. (x and string.format(" at %.2f, %.2f", x, y) or ", no coordinates")) or "unknown")
  add("Hearthstone", Q.bindLocation() or "unknown")
  add("In flight", Q.inFlight() and "yes" or "no")
  if row then
    local s = row.step
    add("Guide", row.section.id .. " (" .. row.section.title .. ")")
    add("Step", "#" .. i .. " " .. row.key .. ", " .. tostring(row.state))
    add("Step place", s.map and (s.map .. " at " .. tostring(s.x) .. ", " .. tostring(s.y)) or "none")
    add("Step text", s.text or "")
    if s.quest then
      local entry = Q.log(s.quest)
      add("Quest", s.quest .. " " .. (entry and (entry.ready and "ready to turn in" or "in log") or "not in log"))
    end
  else
    add("Step", "none")
  end
  local quests = {}
  for id, entry in pairs(Q.logEntries()) do
    local done, total = 0, 0
    for _, obj in ipairs(entry.objectives or {}) do
      total = total + 1
      if obj.finished == true or obj.finished == 1 then done = done + 1 end
    end
    quests[#quests + 1] = id .. (entry.ready and " ready" or (" " .. done .. "/" .. total))
  end
  table.sort(quests)
  add("Quest log", #quests > 0 and table.concat(quests, ", ") or "empty")
  ns.showMacroCopy({ name = "step report", body = table.concat(lines, "\n"), recording = true,
    copyTitle = "Copy this step report" })
end

function ns.followSuggestedQuestSection(section)
  if Q.guidanceMode() ~= "normal" then return end
  section = section or Q.suggestions()[1]
  if not section then return end
  if not Q.resumeActive(section) then Q.jump(section) end
  quiet = true
  ns.showQuestViewer()
end

-- Holiday guides: once a session, 20 s after entering the world, a chat line names each holiday on
-- today that has a guide (Quests > Guides > Holidays), unless it is already finished.
-- `/codex holidays` says it again. db.noHolidayNote turns the login line off.
local holidayNoteDue
function ns.holidayNote(force)
  if not force and (ns.db().noHolidayNote or not Q.guideEnabled()) then return end
  local _, sections = Q.rows()
  local seen, names = {}, {}
  for _, section in ipairs(sections or {}) do
    local key = section.holiday
    if key and not seen[key] and Q.holidayOn(section) then
      local done, total = Q.stepProgress(section)
      if force or total == 0 or done < total then
        seen[key] = true
        names[#names + 1] = Q.HOLIDAY_NAMES[key] or key
      end
    end
  end
  if #names == 0 then
    if force then ns.sayAs("quests", "no holiday with a guide is on today.") end
    return
  end
  local list = #names == 1 and names[1] or (table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names])
  ns.sayAs("quests", Q.plain(list:gsub("^%l", string.upper) .. (#names == 1 and " is" or " are")
    .. " on today: Quests > Guides > Holidays has the guide" .. (#names == 1 and "." or "s.")))
end

-- Prep uses the same quest/position engine as the step viewer. While a
-- Prep detour is active, entering a different dungeon leaves it selected.
function ns.followPrepQuestGuide(section)
  if Q.guidanceMode() == "off" or not section.side or Q.guideMinimum(section) then return end
  if Q.followingPrep(section) then Q.leaveReview()
  else Q.jump(section, nil, nil, nil, true) end
  quiet = true
  ns.showQuestViewer()
end

function ns.returnFromPrepQuestGuide(section)
  if Q.followingPrep(section) then
    Q.returnToRoute()
    quiet = true
    ns.questRefresh()
  end
end

function ns.showQuestViewer()
  if not Q.guideEnabled() then return end
  dismissed = false
  ns.questRefresh()
end

function ns.hideQuestViewer()
  dismissed = true
  ns.questRefresh()
end

-- The minimap button's right-click: show or hide the step window. With nothing to show (no guide
-- for your level yet), the Quests tab says why.
function ns.toggleQuestViewer()
  if viewer and viewer:IsShown() then
    ns.hideQuestViewer()
    return
  end
  ns.showQuestViewer()
  if not (viewer and viewer:IsShown()) then ns.openQuestRoute() end
end

-- The key binding's button (CLICK LevelingCodexStepToggle:LeftButton): show or hide the step window,
-- like the minimap button's right-click.
do
  local b = CreateFrame("Button", "LevelingCodexStepToggle", UIParent)
  b:Hide()
  b:SetScript("OnClick", function() ns.toggleQuestViewer() end)
end

-- The key binding's button (CLICK LevelingCodexStepFocus:LeftButton): move the controller into the
-- step window (D-pad between its buttons, A presses, B leaves), showing it first when it's hidden.
function ns.focusQuestViewer()
  if InCombatLockdown and InCombatLockdown() then
    ns.sayAs("quests", "the step window takes the controller after combat.")
    return false
  end
  if not (viewer and viewer:IsShown()) then ns.showQuestViewer() end
  if not (viewer and viewer:IsShown()) then ns.openQuestRoute(); return false end
  if not ns.gamepad then return false end
  return ns.gamepad.toggle(viewer)
end
do
  local b = CreateFrame("Button", "LevelingCodexStepFocus", UIParent)
  b:Hide()
  b:SetScript("OnClick", function() ns.focusQuestViewer() end)
  -- Next step and Back without the window's focus
  local nb = CreateFrame("Button", "LevelingCodexStepNext", UIParent)
  nb:Hide()
  nb:SetScript("OnClick", function()
    local row = Q.current()
    if row then ns.moveQuestStep(false, row.step.optionalBoss) end
  end)
  local bb = CreateFrame("Button", "LevelingCodexStepBack", UIParent)
  bb:Hide()
  bb:SetScript("OnClick", function() ns.moveQuestStep(true) end)
end

-- /codex resync and Quests > Step > Find my place.
function ns.questResync()
  if not Q.guideEnabled() then ns.openQuestRoute(); return end
  local row = Q.resync()
  ns.questRefresh()
  if row then
    ns.sayAs("quests", Q.plain("found your place from your quest log: " .. (row.section.title or row.section.id) .. " - " .. Q.label(row.step) .. "."))
  else
    ns.sayAs("quests", "found no guide step for your quest log and level here.")
  end
end

function ns.updateQuestSettings()
  Q.update(nil, nil, nil, true)
  ns.questRefresh()
end

function ns.setQuestGuidanceMode(mode)
  local db = ns.db()
  db.noQuestGuide = mode == "off" or nil
  db.questPrepOnly = mode == "prep" or nil
  if mode == "normal" then
    dismissed, quiet = false, true
  else
    ns.setQuestErrand(nil)
    lastRow, flight.suggested = nil, nil
    local section = select(5, Q.rows())
    if section and section.side and (mode == "off" or not Q.followingPrep(section)) then Q.returnToRoute() end
    ns.markTaxi()
  end
  ns.updateQuestSettings()
end

local guidanceModes = { "normal", "prep", "off" }
function ns.setQuestGuidanceIndex(i) ns.setQuestGuidanceMode(guidanceModes[i]) end

function ns.setQuestGuideEnabled(enabled) ns.setQuestGuidanceMode(enabled and "normal" or "off") end

-- Elite quest ahead: Take it (the quest stays on the route) or Skip (it passes, with the quests that
-- need it). The step window's Take it and Skip, and the Quests tab's buttons, come here.
function ns.chooseEliteQuest(id, take)
  if not id then return end
  local name = Q.questName(id)
  Q.setElite(id, take)
  Q.leaveReview()
  if not take then
    ns.sayAs("quests", Q.plain((name or "The elite quest") .. " is skipped. Back asks again."))
  end
  ns.updateQuestSettings()
end

-- Skip <name>: an escort giver who isn't there. The guide goes on without them; Back returns to it.
function ns.skipAwayGiver()
  local name = Q.awayGiver(Q.current())
  if not name then return end
  ns.moveQuestStep(false)
  ns.sayAs("quests", Q.plain(name:sub(1, 1):upper() .. name:sub(2) .. "'s escort is skipped. Back brings it back."))
end

-- Skip until <standing>: a pickup or hand-in the NPC refuses at your reputation (Quests.lua Q.repLock).
function ns.skipRepLocked()
  local row = Q.current()
  if not Q.repSkip(row) then return end
  local lock = row.step.needRep
  ns.moveQuestStep(false)
  ns.sayAs("quests", Q.plain(row.step.name .. " is skipped until you're " .. Q.STANDINGS[lock.standing] .. " with " .. lock.name
    .. ". It returns when you're near " .. (row.step.npc or "the NPC") .. " again. Back brings it back now."))
end

-- Dungeon ahead: Plan <dungeon> (its quests join the route) or Skip.
function ns.planQuestRun(id, on)
  local run = Q.section(id)
  Q.setPlanned(id, on)
  Q.leaveReview()
  if run then
    ns.sayAs("quests", Q.plain(run.title .. (on and " is planned: the run joins your route, and the guide says when to find a group."
      or " is skipped: Quests > Guides > Dungeons can plan it later.")))
  end
  ns.updateQuestSettings()
end

local function observation(kind, id, fields)
  if not recorder then return end
  local db = ns.db()
  db.rec = db.rec or {}
  if #db.rec >= 4000 then
    recorder = false
    ns.sayAs("quests", "quest recorder is full. Use /codex record copy to save its observations.")
    return
  end
  local map, x, y = Q.position()
  local row = fields or {}
  row.type, row.quest, row.map, row.x, row.y = kind, id, map, x, y
  row.npc = Q.plain(try(UnitName, "npc"))
  db.rec[#db.rec + 1] = row
  return row
end

local function recordObjectives()
  if not recorder then return end
  local counts = {}
  for id, entry in pairs(Q.logEntries()) do
    local old = objectiveCounts[id] or {}
    local current = {}
    counts[id] = current
    for i, obj in ipairs(entry.objectives) do
      local have = tonumber(obj.numFulfilled) or (obj.finished and 1 or 0)
      current[i] = have
      if old[i] and have > old[i] then
        observation("complete", id, { name = Q.plain(entry.title), objective = i,
          text = Q.plain(obj.text), count = have, required = obj.numRequired })
      end
    end
  end
  objectiveCounts = counts
end

local function taxiSnapshot()
  local nodes = {}
  for i = 1, tonumber(try(NumTaxiNodes)) or 0 do
    local name, state = try(TaxiNodeName, i), try(TaxiNodeGetType, i)
    if name and state and state ~= "NONE" then nodes[ns.enTaxi(name)] = state end
  end
  return nodes
end

local function recordFlight()
  if not recorder then return end
  local taxi = try(UnitOnTaxi, "player")
  if taxi and not onTaxi then
    observation("fly", nil, { name = flightTarget, text = "Flight started" })
  elseif taxi == false and onTaxi then
    observation("fly", nil, { name = flightTarget, text = "Flight ended" })
    flightTarget = nil
  end
  onTaxi = taxi
end

function ns.questRecord(command)
  if command == "copy" then
    local lines = { "Action\tQuest ID\tName\tNPC\tMap\tX\tY\tObservation" }
    for _, row in ipairs(ns.db().rec or {}) do
      lines[#lines + 1] = table.concat({ row.type, row.quest or "", row.name or "", row.npc or "",
        row.map or "", row.x and string.format("%.2f", row.x) or "", row.y and string.format("%.2f", row.y) or "",
        ns.plain((row.text or ""):gsub("[%c]", " ")) }, "\t")
    end
    ns.showMacroCopy({ name = "quest recorder log", body = table.concat(lines, "\n"), recording = true })
    return
  end
  recorder = not recorder
  if recorder then
    objectiveCounts, onTaxi, flightPaths, flightTarget = {}, try(UnitOnTaxi, "player"), nil, nil
    recordObjectives()
  end
  ns.sayAs("quests", recorder and "quest recorder on. Use /codex record copy to export." or "quest recorder off.")
end

-- Alt, or quest tracker's own hold-back key, stops the Codex's automation.
local function heldBack()
  if try(IsAltKeyDown) then return true end
  return ns.questSupport.modifierHeld()
end

-- quest tracker's own auto-accept / auto-complete handles the quest when it is on.
local function autoAccepting(db) return Q.questAutomationAllowed() and db.questAutoAccept and not ns.questSupport.autoAccept() end
local function autoTurningIn(db) return Q.questAutomationAllowed() and db.questAutoTurnin and not ns.questSupport.autoComplete() end

local function interact(event)
  local id = try(GetQuestID)
  if event == "QUEST_DETAIL" then
    observation("detail", id, { name = Q.plain(try(GetTitleText)), text = Q.plain(try(GetObjectiveText)) })
  end
  local s = Q.autoStep()
  if not id or not s or (s.quest ~= id and Q.realQuest(s.quest) ~= id) or try(InCombatLockdown) ~= false or heldBack() then return end
  local db = ns.db()
  if event == "QUEST_DETAIL" and s.type == "accept" and autoAccepting(db) then
    try(AcceptQuest)
  elseif s.type == "turnin" and autoTurningIn(db) then
    if event == "QUEST_PROGRESS" and try(IsQuestCompletable) == true then
      try(CompleteQuest)
    elseif event == "QUEST_COMPLETE" and try(GetNumQuestChoices) == 0 and (try(GetQuestMoneyToGet) or 0) == 0 then
      try(GetQuestReward, 0)
    end
  end
end

-- The quest reward that sells for the most gets a coin mark and a chat line (Settings > Mark
-- the best-selling quest reward). The Codex never picks a reward for you. A price comes from the
-- item cache: an uncached reward is read again every 0.5 s for 3 s, then the line names the best
-- of the others and says which price didn't load. Every quest window event starts a new run, so
-- a read still waiting for a price stops when the window closes or opens again.
local rewardMark
local rewardRun, rewardSeen = 0, nil
local REWARD_READS = 7 -- the first read and six more, 0.5 s apart

-- Choice i's button: the one QuestInfo tagged as that choice (its type and ID), else by name.
local function rewardButton(i)
  local list = type(QuestInfoRewardsFrame) == "table" and QuestInfoRewardsFrame.RewardButtons
  if type(list) == "table" then
    for _, b in ipairs(list) do
      if type(b) == "table" and b.type == "choice" and try(b.GetID, b) == i and try(b.IsShown, b) then return b end
    end
  end
  return _G["QuestInfoRewardsFrameQuestInfoItem" .. i] or (type(list) == "table" and list[i])
    or _G["QuestRewardItem" .. i]
end

local function nameList(names)
  if #names < 2 then return names[1] or "" end
  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

local function readRewards(choices, reads)
  local seen = { choices = choices, reads = reads, rows = {}, missing = {} }
  for i = 1, choices do
    local name, _, count = try(GetQuestItemInfo, "choice", i)
    local link = try(GetQuestItemLink, "choice", i)
    local price = tonumber(link and select(11, ns.itemInfo(link)))
    local label = Q.plain(name or "") -- Q.plain drops non-ASCII: a name in another alphabet comes out empty
    local row = { name = label ~= "" and label or ("Reward " .. i), count = math.max(1, tonumber(count) or 1) }
    if price then row.value = price * row.count else seen.missing[#seen.missing + 1] = row.name end
    seen.rows[i] = row
  end
  return seen
end

local function markReward(run, reads)
  if run ~= rewardRun then return end -- the quest window closed or opened again
  reads = (reads or 0) + 1
  if rewardMark then rewardMark:Hide() end
  if ns.db().noRewardHint then return end
  local choices = tonumber(try(GetNumQuestChoices)) or 0
  if choices < 2 then return end
  local seen = readRewards(choices, reads)
  rewardSeen = seen
  if #seen.missing > 0 and reads < REWARD_READS then
    seen.result = "waiting for a price"
    ns.after(0.5, function() markReward(run, reads) end) -- item info still loading
    return
  end
  local best, tied = nil, {}
  for i, row in ipairs(seen.rows) do
    if (row.value or 0) > 0 then
      if not best or row.value > seen.rows[best].value then best, tied = i, {}
      elseif row.value == seen.rows[best].value then tied[#tied + 1] = row.name end
    end
  end
  if not best then
    seen.result = #seen.missing > 0 and "no price loaded" or "nothing sells"
    return
  end
  local row = seen.rows[best]
  local line = row.name .. " sells for the most (" .. ns.money(row.value) .. ")"
  if #tied > 0 then line = line .. ", tied with " .. nameList(tied) end
  if #seen.missing == 1 then line = line .. ", but the price of " .. seen.missing[1] .. " didn't load"
  elseif #seen.missing > 1 then line = line .. ", but the prices of " .. nameList(seen.missing) .. " didn't load" end
  ns.sayAs("quests", line .. ".")
  local button = rewardButton(best)
  if type(button) ~= "table" or type(button.GetFrameLevel) ~= "function" then
    seen.result = "no button for " .. row.name
    return
  end
  seen.result = "marked " .. row.name .. " on " .. Q.plain(try(button.GetName, button) or "an unnamed button")
  if not rewardMark then
    -- on UIParent, anchored to the reward: Forever's controller UI walks the quest window's own
    -- children, and a Codex frame among them could run its code tainted
    rewardMark = CreateFrame("Frame", "LevelingCodexRewardMark", UIParent)
    rewardMark:SetSize(18, 18)
    try(rewardMark.EnableMouse, rewardMark, false)
    -- gone with the reward button (QUEST_FINISHED hides it too)
    rewardMark:SetScript("OnUpdate", function(self)
      local b = self.anchor
      if not (b and b.IsVisible and b:IsVisible()) then self:Hide() end
    end)
    rewardMark.icon = rewardMark:CreateTexture(nil, "OVERLAY")
    rewardMark.icon:SetAllPoints()
    ns.setIcon(rewardMark.icon, "INV_Misc_Coin_02")
  end
  rewardMark.anchor = button
  ns.stackAbove(rewardMark, button)
  rewardMark:ClearAllPoints()
  rewardMark:SetPoint("TOPLEFT", button, "TOPLEFT", -4, 4)
  rewardMark:Show()
end

local function sameTitle(a, b)
  return type(a) == "string" and type(b) == "string" and Q.plain(a):lower() == Q.plain(b):lower()
end

-- Many NPCs open a gossip or greeting list before the quest window. With auto-accept or
-- auto-turn-in on, pick the guide's current quest there (never another; Alt or quest tracker's key holds it back).
local function pickFromList(event)
  local s = Q.autoStep()
  if not s or not s.quest or try(InCombatLockdown) ~= false or heldBack() then return end
  local db = ns.db()
  local accept = s.type == "accept" and autoAccepting(db)
  local turnin = s.type == "turnin" and autoTurningIn(db)
  if not accept and not turnin then return end
  if event == "GOSSIP_SHOW" then
    local G = C_GossipInfo
    if type(G) ~= "table" then return end
    local list = try(accept and G.GetAvailableQuests or G.GetActiveQuests)
    for _, q in ipairs(type(list) == "table" and list or {}) do
      if type(q) == "table" and (q.questID == s.quest or sameTitle(q.title, s.name)) then
        try(accept and G.SelectAvailableQuest or G.SelectActiveQuest, q.questID)
        return true
      end
    end
    return
  end
  for i = 1, tonumber(try(accept and GetNumAvailableQuests or GetNumActiveQuests)) or 0 do
    local id
    if accept then id = select(5, try(GetAvailableQuestInfo, i)) else id = try(GetActiveQuestID, i) end
    if id == s.quest or sameTitle(try(accept and GetAvailableTitle or GetActiveTitle, i), s.name) then
      try(accept and SelectAvailableQuest or SelectActiveQuest, i)
      return true
    end
  end
end

-- Travel automation (Settings > Auto-fly: take the guide's flights and binds, off by default): the
-- flight master's and innkeeper's gossip options and the step's flight. Alt holds it back, and
-- nothing happens in combat. The bind's own popup is the player's: accepting or hiding a Blizzard
-- popup from addon code is blocked ("blocked from an action only available to the Blizzard UI")
-- and taints the popups, so the next protected one (the Spirit Healer's Accept) is blocked too.
local function travelAllowed()
  return Q.questAutomationAllowed() and ns.db().questAutoTravel and try(InCombatLockdown) == false and not try(IsAltKeyDown)
end

-- A bind step only binds at its own inn: you must be near the step's innkeeper.
local function nearStep(step)
  local _, yards = Q.vector(step, Q.position())
  return yards and yards <= Q.arrived() * 2
end

local GOSSIP = {
  taxi = { icon = "TaxiGossipIcon", words = { "where i can fly", "i need a ride" } },
  binder = { icon = "BinderGossipIcon", words = { "inn your home", "make this inn" } },
}

local function gossipIs(option, kind)
  local want = GOSSIP[kind]
  if option.type == kind then return true end
  local icon = option.icon
  if type(icon) == "string" and icon:find(want.icon, 1, true) then return true end
  if type(icon) == "number" and icon == try(GetFileIDFromPath, "Interface\\GossipFrame\\" .. want.icon) then
    return true
  end
  local name = type(option.name) == "string" and Q.plain(option.name):lower() or ""
  for _, word in ipairs(want.words) do
    if name:find(word, 1, true) then return true end
  end
  return false
end

local function pickGossip(kind)
  local G = C_GossipInfo
  local options = type(G) == "table" and try(G.GetOptions)
  if type(options) == "table" then
    for _, option in ipairs(options) do
      if type(option) == "table" and option.gossipOptionID and gossipIs(option, kind) then
        try(G.SelectOption, option.gossipOptionID)
        return true
      end
    end
    return false
  end
  local list = { try(GetGossipOptions) } -- classic: text, type pairs
  for i = 1, #list, 2 do
    if gossipIs({ name = list[i], type = list[i + 1] }, kind) then
      try(SelectGossipOption, (i + 1) / 2)
      return true
    end
  end
  return false
end

local function travelGossip()
  if not travelAllowed() then return end
  local s = Q.autoStep()
  if Q.flightStep() or (s and s.type == "getfp") or Q.atPlannedFlightMaster() then
    pickGossip("taxi")
  elseif s and s.type == "sethearth" and nearStep(s) then
    pickGossip("binder")
  end
end

-- Dialogue (Settings > Pick the guide's dialogue options, on by default; Zygor's auto gossip): a step's
-- `gossip` (option text, or a list of them, or a gossipOptionID) is picked at its NPC, and on a "talk to
-- X" objective step the one chat option X offers is picked, page after page, until the objective is
-- done. Never a vendor, trainer, flight or bind option, never two chat options to choose between,
-- at most GOSSIP_MAX picks a step; Alt (or quest tracker's key) and combat hold it back.
-- A function, not a do block: the main chunk is at Lua's 200-local limit here.
;(function()
  local GOSSIP_MAX, picks, pickedFor = 8, 0, nil
  local CHAT_ICON = 132060
  local NOT_CHAT = { "browse your goods", "where i can fly", "i need a ride", "inn your home", "make this inn",
    "train", "teach me", "bank", "auction", "stable", "repair" }

  local function low(text) return type(text) == "string" and Q.plain(text):lower() or "" end

  local function isChat(option)
    if option.type == "gossip" then return true end
    local icon = option.icon
    if icon == CHAT_ICON or (type(icon) == "string" and icon:find("GossipGossipIcon", 1, true)) then return true end
    if type(icon) == "number" and icon == try(GetFileIDFromPath, "Interface\\GossipFrame\\GossipGossipIcon") then
      return true
    end
    if icon == nil and option.type == nil then
      local name = low(option.name)
      if name == "" then return false end
      for _, word in ipairs(NOT_CHAT) do
        if name:find(word, 1, true) then return false end
      end
      return true
    end
    return false
  end

  local function options()
    local G = C_GossipInfo
    local list = type(G) == "table" and try(G.GetOptions)
    if type(list) == "table" then
      local out = {}
      for _, o in ipairs(list) do
        if type(o) == "table" and o.gossipOptionID then
          out[#out + 1] = { id = o.gossipOptionID, name = o.name, icon = o.icon, type = o.type, modern = true }
        end
      end
      return out
    end
    local raw, out = { try(GetGossipOptions) }, {}
    for i = 1, #raw, 2 do out[#out + 1] = { id = (i + 1) / 2, name = raw[i], type = raw[i + 1] } end
    return out
  end

  local function pickOption(o)
    if o.modern then try(C_GossipInfo.SelectOption, o.id) else try(SelectGossipOption, o.id) end
    return true
  end

  -- The NPC you're talking to is the step's (by its npc, else its name in the step text).
  local function stepNPC(s, name)
    if name == "" then return false end
    if s.npc then return low(s.npc) == name end
    return low(s.text):find(name, 1, true) ~= nil
  end

  local function talkStep(s)
    if s.type ~= "complete" or not s.quest then return false end
    local text = low(s.text)
    return text:find("talk to", 1, true) or text:find("speak with", 1, true) or text:find("speak to", 1, true)
      or text:find("dialogue", 1, true)
  end

  function ns.gossipAllowed()
    return Q.questAutomationAllowed() and not ns.db().noAutoGossip and try(InCombatLockdown) == false and not heldBack()
  end

  function ns.stepGossip()
    if not ns.gossipAllowed() then return end
    local s = Q.autoStep()
    if not s then return end
    if pickedFor ~= s then pickedFor, picks = s, 0 end
    if picks >= GOSSIP_MAX then return end
    local npc = low(ns.unitName("npc"))
    local list = options()
    if s.gossip and (not s.npc or stepNPC(s, npc)) then
      local wants = type(s.gossip) == "table" and s.gossip or { s.gossip }
      for _, want in ipairs(wants) do
        for _, o in ipairs(list) do
          if (type(want) == "number" and o.modern and o.id == want)
            or (type(want) == "string" and low(o.name):find(low(want), 1, true)) then
            picks = picks + 1
            return pickOption(o)
          end
        end
      end
    end
    if talkStep(s) and stepNPC(s, npc) then
      local chat
      for _, o in ipairs(list) do
        if isChat(o) then
          if chat then return end -- a choice to make: the player's
          chat = o
        end
      end
      if chat then
        picks = picks + 1
        return pickOption(chat)
      end
    end
  end
end)()

-- The flight map: mark the guide's flight (a Fly step's, else the travel plan's from here) and,
-- with travel automation on, take it.
local function takeFlight(nodes)
  local target, note = Q.flightTarget(nodes)
  flight.suggested = target and Q.plain(target):lower()
  ns.markTaxi(target, nil, note)
  if not (target and travelAllowed()) then return end
  local want = Q.plain(target):lower()
  for i = 1, tonumber(try(NumTaxiNodes)) or 0 do
    local name = ns.enTaxi(try(TaxiNodeName, i))
    if type(name) == "string" and Q.plain(name):lower() == want then
      if try(TaxiNodeGetType, i) == "REACHABLE" then
        -- Forever needs the same route initialization as hovering its map button,
        -- especially when the destination is reached through connecting hubs.
        local button = _G["TaxiButton" .. i]
        if button and type(TaxiNodeOnButtonEnter) == "function" then
          try(TaxiNodeOnButtonEnter, button)
        end
        ns.sayAs("quests", "flying to " .. Q.plain(name) .. ". Hold Alt at the flight master to pick your own flight.")
        try(TakeTaxiNode, i)
      end
      return
    end
  end
end

-- A boss died: ENCOUNTER_END (encounterID, name, difficulty, size, success) or BOSS_KILL
-- (encounterID, name). A rare without an encounter can be marked defeated or skipped. Never the combat log:
-- Forever blocks addons from registering or unregistering COMBAT_LOG_EVENT_UNFILTERED ("blocked
-- from an action only available to the Blizzard UI", reported as UNKNOWN()).
local function bossEvent(event, a, b, e)
  if event == "ENCOUNTER_START" then
    return Q.bossStarted(tonumber(a), b)
  elseif event == "ENCOUNTER_END" then
    if e == 1 or e == true then return Q.bossDown(tonumber(a), b) end
  elseif event == "BOSS_KILL" then
    return Q.bossDown(tonumber(a), b)
  end
end

local function handle(event, a, b, c, d, e)
  if (event == "QUEST_LOG_UPDATE" or event == "QUEST_REMOVED")
      and Q.burst(event, tonumber(a), function() handle("QUEST_LOG_UPDATE") end) then
    return
  end
  -- A kill can change several reputations at once, each with its own UPDATE_FACTION: read them once,
  -- half a second after the last, and recalculate only while you're on a reputation guide's step.
  if event == "UPDATE_FACTION" then
    Q.factionsChanged()
    if Q.factionPending then return end
    Q.factionPending = true
    ns.after(0.5, function()
      Q.factionPending = false
      Q.factionsChanged()
      if Q.repWatching() then
        Q.update(event)
        ns.questRefresh()
      elseif ns.refreshTab then
        ns.refreshTab("quests")
      end
    end)
    return
  end
  if event == "GROUP_ROLES_CHANGED" or event == "PLAYER_ROLES_ASSIGNED" then ns.questRefreshSoon(); return end
  if event == "GOSSIP_SHOW" or event == "QUEST_GREETING" or event == "QUEST_DETAIL" or event == "MERCHANT_SHOW"
      or event == "TRAINER_SHOW" then
    errandDone() -- talking to the NPC the arrow led to ends the side trip
    if event == "TRAINER_SHOW" then
      -- a class trainer (not a profession one): its Train step is done once you close the window
      Q.classTrainerOpen = try(IsTradeskillTrainer) ~= true
    end
    if event == "MERCHANT_SHOW" or event == "TRAINER_SHOW" then return end
  end
  if event == "TRAINER_CLOSED" then
    if Q.classTrainerOpen then
      Q.classTrainerOpen = false
      Q.trainerVisited(tonumber(try(UnitLevel, "player")))
      Q.update(nil, nil, nil, true)
      ns.questRefresh()
    end
    return
  end
  if event == "SPELLS_CHANGED" or event == "LEARNED_SPELL_IN_TAB" then
    local row = Q.current()
    if row and row.step.type == "train" then Q.update(nil, nil, nil, true); ns.questRefresh() end
    return
  end
  if event == "ENCOUNTER_START" or event == "ENCOUNTER_END" or event == "BOSS_KILL" then
    if bossEvent(event, a, b, e) then ns.questRefresh() end
    return
  end
  if event == "QUEST_DETAIL" or event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE" or event == "QUEST_FINISHED" then
    rewardRun = rewardRun + 1
    if rewardSeen and rewardSeen.result == "waiting for a price" then
      rewardSeen.result = "the window closed while waiting for a price"
    end
    if rewardMark then rewardMark:Hide() end
    if event == "QUEST_FINISHED" then return end
    interact(event)
    if event == "QUEST_COMPLETE" then markReward(rewardRun) end
    return
  end
  if event == "GOSSIP_SHOW" or event == "QUEST_GREETING" then
    if not pickFromList(event) and event == "GOSSIP_SHOW" and not ns.stepGossip() then travelGossip() end
    return
  end
  if event == "CHAT_MSG_COMBAT_XP_GAIN" then
    noteKill(a)
    return
  end
  if event == "PLAYER_XP_UPDATE" then
    local row = Q.current()
    if not (row and row.step.type == "grind") then return end
  end
  if event == "BAG_UPDATE_DELAYED" then
    -- the item button's count now; the route's items are counted over the next frames
    if Q.BAG_DELAY and Q.BAG_DELAY > 0 then updateItemButton() end
    Q.bagsChangedSoon(function(changed)
      if changed then
        quiet = true
        ns.questRefresh()
      elseif not (Q.BAG_DELAY and Q.BAG_DELAY > 0) then
        updateItemButton()
      end
    end)
    return
  end
  if event == "PLAYER_REGEN_DISABLED" then inCombat = true; updateItemButton(); return end
  if event == "PLAYER_REGEN_ENABLED" then
    inCombat = false
    if comfortPending then applyComfort() end
    if not Q.guideEnabled() then updateQuestWatch() end
  end
  if event == "PLAYER_REGEN_ENABLED" and itemPending then
    updateItemButton()
    return
  end
  if event == "PLAYER_REGEN_ENABLED" then return end
  local id = event == "QUEST_ACCEPTED" and (tonumber(b) or tonumber(a)) or tonumber(a)
  local old = id and Q.log(id)
  Q.update(event, id, event == "PLAYER_LEVEL_UP" and id or nil)
  local nodes = event == "TAXIMAP_OPENED" and taxiSnapshot()
  if nodes then
    for name, kind in pairs(nodes) do
      if kind == "CURRENT" then flight.origin = Q.plain(name) end
    end
    Q.learnFlights(nodes)
    if Q.guideEnabled() then takeFlight(nodes) end
  end
  if Q.guideEnabled() and (event == "HEARTHSTONE_BOUND" or event == "PLAYER_BIND_CHANGED") then
    Q.acknowledge("sethearth", function(step)
      local _, distance = Q.vector(step, Q.position())
      return distance and distance <= Q.arrived()
    end)
  end
  if event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD" then
    Q.checkPosition()
  end
  if event == "PLAYER_ENTERING_WORLD" and not holidayNoteDue then
    holidayNoteDue = true
    ns.after(20, function() ns.holidayNote() end)
    ns.applyQuestSparkle()
  end
  if recorder then
    if event == "QUEST_ACCEPTED" or event == "QUEST_TURNED_IN" then
      local entry = (id and Q.log(id)) or old
      local name = entry and entry.title or try(C_QuestLog and C_QuestLog.GetTitleForQuestID, id)
      local labels = {}
      if event == "QUEST_ACCEPTED" then
        for _, obj in ipairs(entry and entry.objectives or {}) do labels[#labels + 1] = Q.plain(obj.text) end
      end
      observation(event == "QUEST_ACCEPTED" and "accept" or "turnin", id, {
        name = Q.plain(name), level = entry and entry.level, text = table.concat(labels, " / "),
      })
    elseif event == "HEARTHSTONE_BOUND" or event == "PLAYER_BIND_CHANGED" then
      observation("sethearth", nil, { name = Q.plain(ns.bindText()) })
    elseif nodes then
      for name, state in pairs(nodes) do
        if state == "CURRENT" and flightPaths and not flightPaths[name] then
          observation("getfp", nil, { name = Q.plain(name) })
        end
      end
      flightPaths = nodes
    elseif event == "NEW_TAXI_PATH" then
      observation("getfp", nil, { text = "New flight path learned" })
    end
    recordObjectives()
  end
  ns.questRefresh()
end

-- external quest tracker can appear, hide or move without a quest event: check every tick, and
-- move the item and target buttons (placed by screen position) when the window moved with it.
local followLeft, followTop
local function followTracker()
  if not viewer or not viewer:IsShown() then return end
  place()
  if placedBy ~= "left" and placedBy ~= "right" then return end
  local left, top = try(viewer.GetLeft, viewer), try(viewer.GetTop, viewer)
  if left ~= followLeft or top ~= followTop then
    followLeft, followTop = left, top
    updateItemButton()
  end
end

function ns.startQuestGuide()
  for _, ev in ipairs({ "PLAYER_LEVEL_UP", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE",
    "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "ZONE_CHANGED_NEW_AREA", "TAXIMAP_OPENED", "NEW_TAXI_PATH",
    "QUEST_QUERY_COMPLETE", "PLAYER_CONTROL_GAINED",
    "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "HEARTHSTONE_BOUND", "PLAYER_BIND_CHANGED",
    "GOSSIP_SHOW", "QUEST_GREETING", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED",
    "PLAYER_XP_UPDATE", "CHAT_MSG_COMBAT_XP_GAIN", "QUEST_FINISHED", "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL",
    "PLAYER_REGEN_DISABLED", "MERCHANT_SHOW", "TRAINER_SHOW", "TRAINER_CLOSED", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB",
    "UPDATE_FACTION", "GROUP_ROLES_CHANGED", "PLAYER_ROLES_ASSIGNED" }) do
    pcall(events.RegisterEvent, events, ev)
  end
  if ns.perfWatch then ns.perfWatch(events, "QuestGuide.lua") end
  events:SetScript("OnEvent", function(_, ...) handle(...) end)
  Q.update()
  if type(GetQuestsCompleted) == "function" then try(QueryQuestsCompleted) end
  ns.questRefresh()
  if type(TakeTaxiNode) == "function" then
    try(hooksecurefunc, "TakeTaxiNode", function(node)
      local row = Q.current()
      local destination = Q.plain(ns.enTaxi(try(TaxiNodeName, node)))
      if destination:lower() == flight.suggested then Q.startGuidedFlight() end
      flight = { to = destination, from = flight.origin, map = row and row.step.map }
      if recorder then flightTarget = Q.plain(try(TaxiNodeName, node)) end
      if ns.stats then ns.stats.count("flights") end
    end)
  end
  ns.startQuestParty()
  if ns.startServiceFinder then ns.startServiceFinder() end
  ns.every(0.25, function()
    if not Q.guideEnabled() then recordFlight(); return end
    tickFlight()
    recordFlight()
    followTracker()
    if Q.checkPosition() then ns.questRefresh() else paintArrow(); updateMapPin(); ns.questNextDistances() end
  end)
end

function ns.questDebugLines()
  local groups = {
    { "C_QuestLog", C_QuestLog, "IsQuestFlaggedCompleted", "IsComplete", "GetNumQuestLogEntries", "GetInfo",
      "GetQuestIDForLogIndex", "GetQuestObjectives", "GetMaxNumQuestsCanAccept", "GetAllCompletedQuestIDs" },
    { "Classic quest APIs", _G, "GetNumQuestLogEntries", "GetQuestLogTitle", "GetQuestLogLeaderBoard",
      "IsQuestFlaggedCompleted", "GetQuestsCompleted", "QueryQuestsCompleted" },
    { "C_Map", C_Map, "GetBestMapForUnit", "GetPlayerMapPosition", "GetMapInfo", "GetMapWorldSize", "SetUserWaypoint",
      "GetUserWaypoint", "ClearUserWaypoint", "CanSetUserWaypointOnMap" },
    { "C_SuperTrack", C_SuperTrack, "SetSuperTrackedUserWaypoint" },
    { "waypoint provider", TomTom, "AddWaypoint" },
    { "Facing", _G, "GetPlayerFacing" },
    { "Death", _G, "UnitIsGhost" },
    { "XP", _G, "UnitXP", "UnitXPMax", "GetXPExhaustion", "GetQuestLogRewardXP" },
    { "Rewards", _G, "GetQuestItemInfo", "GetQuestItemLink", "GetItemInfo" },
    { "C_Item", C_Item, "GetItemInfo" },
    { "C_DeathInfo", C_DeathInfo, "GetCorpseMapPosition" },
    { "Tracker", C_QuestLog, "AddQuestWatch", "RemoveQuestWatch", "GetQuestWatchType" },
    { "Classic tracker and map", _G, "AddQuestWatch", "RemoveQuestWatch", "IsQuestWatched", "OpenWorldMap", "ToggleWorldMap" },
    { "Flights and binds", _G, "UnitOnTaxi", "GetBindLocation", "NumTaxiNodes", "TaxiNodeGetType" },
    { "C_TaxiMap", C_TaxiMap, "GetTaxiNodesForMap", "GetAllTaxiNodes" },
    { "Gossip", C_GossipInfo, "GetAvailableQuests", "GetActiveQuests", "SelectAvailableQuest", "SelectActiveQuest",
      "GetOptions", "SelectOption" },
    { "Travel", _G, "TakeTaxiNode", "GetGossipOptions", "SelectGossipOption" },
    { "Greeting", _G, "GetNumAvailableQuests", "GetNumActiveQuests", "SelectAvailableQuest", "SelectActiveQuest" },
  }
  local lines = { Q.placeDebug(), "Quest guide APIs (+: present, -: absent)" }
  for _, group in ipairs(groups) do
    local bits = {}
    for i = 3, #group do
      local key = group[i]
      bits[#bits + 1] = (group[2] and type(group[2][key]) == "function" and "+" or "-") .. key
    end
    lines[#lines + 1] = group[1] .. ": " .. table.concat(bits, " ")
  end
  local frames = {}
  for _, name in ipairs({ "QuestInfoRewardsFrameQuestInfoItem1", "QuestInfoRewardsFrame", "QuestRewardItem1" }) do
    frames[#frames + 1] = (_G[name] and "+" or "-") .. name
  end
  lines[#lines + 1] = "Reward buttons: " .. table.concat(frames, " ")
  local seen = rewardSeen
  if seen then
    local bits = {}
    for i, row in ipairs(seen.rows) do
      bits[i] = row.name .. (row.count > 1 and (" x" .. row.count) or "") .. " "
        .. (row.value and ns.money(row.value) or "price not loaded")
    end
    lines[#lines + 1] = "reward mark: " .. seen.choices .. " choices (" .. table.concat(bits, ", ") .. "), "
      .. seen.reads .. (seen.reads == 1 and " read; " or " reads; ") .. tostring(seen.result)
      .. (ns.db().noRewardHint and " (now turned off)" or "")
  else
    lines[#lines + 1] = "reward mark: no reward choice seen this session" .. (ns.db().noRewardHint and " (turned off)" or "")
  end
  local known, probed, old = Q.flightDebug()
  lines[#lines + 1] = "Known flight paths: " .. known .. ((old or 0) > 0 and (", " .. old .. " saved by an older Codex (unconfirmed)") or "")
    .. (probed and (" (" .. probed .. " in C_TaxiMap's list)") or " (no C_TaxiMap)")
    .. ". Hearth: " .. Q.plain(Q.bindLocation() or "unknown") .. ". Arrow art: " .. tostring(arrowFile or "text only")
  local goal = ns.questArrowGoal()
  local flight = goal and goal.spot and (goal.spot.to or goal.spot.flight)
  if flight then
    lines[#lines + 1] = "arrow's flight: " .. Q.plain(flight) .. ", "
      .. (Q.knownFlight(flight) and ("yours, " .. Q.plain(Q.flightProof(flight) or "saved earlier")) or "not yours yet")
  end
  lines[#lines + 1] = "step sound: " .. (ns.db().questNoSound and "off, " or "") .. "played " .. sounds.n
    .. (sounds.n == 1 and " time" or " times") .. " this session" .. (sounds.last and (", last for " .. sounds.last) or "")
  return lines
end

-- "1 quest", "3 quests".
function ns.questCount(n)
  return n .. (n == 1 and " quest" or " quests")
end

-- Not now: the best ready run steps aside for Q.RUN_REST_LEVELS levels and the next one, if any, takes the button.
function ns.restQuestRun(run)
  if not run then return end
  Q.restRun(run.id)
  local nextRun = Q.readyRun()
  ns.sayAs("quests", Q.plain(run.title .. " is set aside until level " .. (Q.runRested(run.id) or "")
    .. (nextRun and (". Next suggestion: " .. nextRun.title .. ".") or ". No other run is ready yet.")))
  ns.updateQuestSettings()
end

-- The dungeon button's tooltip: why this run, the other ready runs, and the other dungeons at your level.
function ns.dungeonButtonTip(b)
  local run, inLog, runs = Q.readyRun()
  if not run then
    -- no run ready: the dungeons at your level and what each still needs
    local rows, gold, soft, dim = {}, { 1, 0.82, 0 }, { 0.82, 0.82, 0.82 }, { 0.6, 0.6, 0.6 }
    b.tipTitle = "Dungeons at your level"
    b.tipText = "No run is ready yet: plan one and pick up its quests outdoors first."
    for i, o in ipairs(Q.dungeonOptions()) do
      if i > 5 then break end
      local s = o.section
      local state = o.rested and ("set aside to " .. o.rested) or not o.planned and "not planned"
        or o.left > 0 and (o.left .. (o.left == 1 and " pickup" or " pickups") .. " left")
        or o.inLog == 0 and "no quests yet" or "ready"
      rows[#rows + 1] = { Q.plain(s.title) .. " (" .. s.levels[1] .. "-" .. s.levels[2] .. ")", state, soft, dim }
    end
    rows[#rows + 1] = { " " }
    rows[#rows + 1] = { "Click: open the first one's guide page.", nil, dim }
    b.tipRows = rows
    return
  end
  b.tipTitle = "Find a group for " .. Q.plain(run.title)
  local lo, hi = run.levels[1], run.levels[2]
  local lvl = UnitLevel("player") or lo
  local fit = lvl > hi and ("You're " .. (lvl - hi) .. " over its levels (" .. lo .. "-" .. hi .. "), so go soon.")
    or ("Levels " .. lo .. "-" .. hi .. ": a good fit now.")
  b.tipText = ns.questCount(inLog) .. " in your log, outdoor pickups done. " .. fit
  local rows, gold, soft, dim = {}, { 1, 0.82, 0 }, { 0.82, 0.82, 0.82 }, { 0.6, 0.6, 0.6 }
  local shown = { [run.id] = true }
  if runs and runs[2] then
    rows[#rows + 1] = { " " }
    rows[#rows + 1] = { "ALSO READY", nil, gold }
    for i = 2, math.min(#runs, 4) do
      local r = runs[i]
      shown[r.section.id] = true
      rows[#rows + 1] = { Q.plain(r.section.title), ns.questCount(r.inLog), soft, soft }
    end
  end
  local others = 0
  for _, o in ipairs(Q.dungeonOptions()) do
    if not shown[o.section.id] and others < 4 then
      if others == 0 then
        rows[#rows + 1] = { " " }
        rows[#rows + 1] = { "ALSO AT YOUR LEVEL", nil, gold }
      end
      others = others + 1
      local s = o.section
      local state = o.rested and ("set aside to " .. o.rested)
        or not o.planned and "not planned"
        or o.left > 0 and (o.left .. (o.left == 1 and " pickup" or " pickups") .. " left")
        or o.inLog == 0 and "no quests yet"
        or "ready"
      rows[#rows + 1] = { Q.plain(s.title) .. " (" .. s.levels[1] .. "-" .. s.levels[2] .. ")", state, soft, dim }
    end
  end
  rows[#rows + 1] = { " " }
  rows[#rows + 1] = { "Click: its checklist. Right-click: not now, suggest another.", nil, dim }
  b.tipRows = rows
end

