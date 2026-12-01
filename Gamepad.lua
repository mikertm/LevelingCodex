-- Controller navigation for the Codex's own windows. Keep it local: joining
-- Forever's frame manager changes Blizzard's protected bindings and action bars.
-- D-pad moves the highlight, A presses, right stick scrolls, LB/RB switch tabs,
-- and B closes. The controller is handed back to the game during combat.

local _, ns = ...

local G = {}
ns.gamepad = G

local states = {} -- frame -> { opts, order, used, focus, keep, stickY }
local active       -- the newest visible Codex window
local showOrder = 0
local main        -- the window (opts.main), for /codex debug
local highlight   -- LevelingCodexPadFocus, shared by the window and the copy box

local DIRS = { PADDUP = { 0, -1 }, PADDDOWN = { 0, 1 }, PADDLEFT = { -1, 0 }, PADDRIGHT = { 1, 0 } }
local GOLD = { 1, 0.82, 0 } -- Forever's default focus colour
local STICK_SPEED = 600     -- pixels a second at full tilt

local function inCombat() return InCombatLockdown and InCombatLockdown() end

function G.inUse()
  local ui = type(InputUtil) == "table" and InputUtil.IsGamepadUIEnabled
  if type(ui) == "function" then
    local ok, on = pcall(ui)
    if ok and on then return true end
  end
  if type(IsUsingGamepad) == "function" then
    local ok, on = pcall(IsUsingGamepad)
    if ok and on then return true end
  end
  return false
end

local function propagate(f, on)
  if f.SetPropagateGamePadInput and not inCombat() then pcall(f.SetPropagateGamePadInput, f, on) end
end

local function shown(f)
  local ok, v = pcall(f.IsShown, f)
  return ok and v
end

local function inside(piece, f)
  for _ = 1, 12 do
    if not piece then return false end
    if piece == f then return true end
    local ok, p = pcall(piece.GetParent, piece)
    piece = ok and p or nil
  end
  return false
end

local function makeHighlight()
  local h = CreateFrame("Frame", "LevelingCodexPadFocus", UIParent)
  h:EnableMouse(false)
  h.edges = {}
  for i = 1, 4 do
    local t = h:CreateTexture(nil, "OVERLAY")
    t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    h.edges[i] = t
  end
  local e = h.edges
  e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(2)
  e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(2)
  e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(2)
  e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(2)
  h:Hide()
  return h
end

local function tooltip(piece, on)
  if not piece then return end
  local ok, fn = pcall(piece.GetScript, piece, on and "OnEnter" or "OnLeave")
  if ok and fn then pcall(fn, piece) end
end

local function hideHighlight(f)
  if highlight and (not f or inside(highlight.target, f)) then
    tooltip(highlight.target, false)
    highlight.target = nil
    highlight:Hide()
  end
end

local function list(st)
  if not st.opts.focusables then return {} end
  local ok, items = pcall(st.opts.focusables)
  local visible = {}
  if ok and type(items) == "table" then
    for _, item in ipairs(items) do
      if shown(item.frame) then visible[#visible + 1] = item end
    end
  end
  return visible
end

-- Bring a content piece into view (the header and tabs are fixed and never scroll).
local function scrollTo(st, item)
  local sc = st.opts.scroll
  if not sc or item.fixed then return end
  local okOff, off = pcall(sc.GetVerticalScroll, sc)
  off = okOff and tonumber(off) or 0
  local okH, visible = pcall(sc.GetHeight, sc)
  visible = (okH and tonumber(visible) and visible > 0) and visible or 480
  if item.y >= off and item.y <= off + visible then return end
  local okR, range = pcall(sc.GetVerticalScrollRange, sc)
  range = (okR and tonumber(range)) or 0
  local want = math.max(0, math.min(item.y - visible / 2, range))
  pcall(sc.SetVerticalScroll, sc, want)
end

-- Region coordinates are in the region's own scale. Compare the rectangles in
-- screen coordinates, then anchor the outline in the focused control's units.
local function bounds(f)
  local l, b, r, t = f:GetLeft(), f:GetBottom(), f:GetRight(), f:GetTop()
  if not (l and b and r and t) or l >= r or b >= t then return end
  local scale = f.GetEffectiveScale and f:GetEffectiveScale() or 1
  if scale <= 0 then return end
  return l * scale, b * scale, r * scale, t * scale, scale
end

local function paintHighlight(st)
  local item = st.focus
  if not (highlight and item and highlight.target == item.frame) then return end
  local target = item.frame
  local left, top, right, bottom = 1, -1, -1, 1
  local l, b, r, t, scale = bounds(target)
  if scale then
    local function trim(frame)
      local x1, y1, x2, y2 = bounds(frame)
      if x1 then
        left, bottom = math.max(left, (x1 - l) / scale), math.max(bottom, (y1 - b) / scale)
        right, top = math.min(right, (x2 - r) / scale), math.min(top, (y2 - t) / scale)
      end
    end
    trim(UIParent)
    trim(st.frame)
    if not item.fixed and st.opts.scroll then trim(st.opts.scroll) end
    if (r - l) / scale + right - left < 4 or (t - b) / scale + top - bottom < 4 then
      if highlight:IsShown() then tooltip(target, false) end
      highlight:Hide()
      return
    end
  end
  highlight:ClearAllPoints()
  highlight:SetPoint("TOPLEFT", target, "TOPLEFT", left, top)
  highlight:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", right, bottom)
  highlight:Show()
end

local function focusOn(st, item)
  local old = highlight and highlight.target
  if old and old ~= item.frame then tooltip(old, false) end
  st.focus = item
  highlight = highlight or makeHighlight()
  scrollTo(st, item)
  if highlight:GetParent() ~= item.frame then highlight:SetParent(item.frame) end
  highlight:SetFrameStrata(item.frame:GetFrameStrata())
  highlight:SetFrameLevel(item.frame:GetFrameLevel() + 1)
  highlight.target = item.frame
  paintHighlight(st)
  if old ~= item.frame and highlight:IsShown() then tooltip(item.frame, true) end
end

-- Focus the piece nearest to (x, y), or the first piece of the content in reading order (the
-- header and tabs only when the content has nothing to press).
local function refocus(f, st, x, y)
  local items = list(st)
  local best, bestScore
  for _, it in ipairs(items) do
    local score
    if x then score = (it.x - x) ^ 2 + (it.y - y) ^ 2
    else score = (it.fixed and 1e9 or 0) + it.y * 10000 + it.x end
    if not best or score < bestScore then best, bestScore = it, score end
  end
  if best then focusOn(st, best) else hideHighlight(f) end
end

local ROW = 8 -- pieces within this many pixels up or down share a row

-- Up/down: the nearest row in that direction, then the piece in it closest across. Left/right: the
-- nearest piece in that direction on the same row.
local function step(st, dir)
  local cur = st.focus
  if not cur then return end
  local items = list(st)
  local x, y = cur.x, cur.y
  for _, it in ipairs(items) do
    if it.frame == cur.frame then x, y = it.x, it.y end
  end
  local best, bestKey
  if dir[2] ~= 0 then
    local nearest
    for _, it in ipairs(items) do
      local along = (it.y - y) * dir[2]
      if it.frame ~= cur.frame and along > ROW and (not nearest or along < nearest) then nearest = along end
    end
    if not nearest then return end
    for _, it in ipairs(items) do
      local along = (it.y - y) * dir[2]
      if it.frame ~= cur.frame and along > ROW and along <= nearest + ROW then
        local key = math.abs(it.x - x)
        if not best or key < bestKey then best, bestKey = it, key end
      end
    end
  else
    for _, it in ipairs(items) do
      local along = (it.x - x) * dir[1]
      if it.frame ~= cur.frame and along > 0 and math.abs(it.y - y) <= ROW then
        if not best or along < bestKey then best, bestKey = it, along end
      end
    end
  end
  if best then focusOn(st, best) end
end

local function press(st)
  local piece = st.focus and st.focus.frame
  if not (piece and shown(piece) and highlight and highlight:IsShown()) then return end
  if type(piece.Click) == "function" then pcall(piece.Click, piece)
  elseif type(piece.SetFocus) == "function" then pcall(piece.SetFocus, piece) end
end

-- After the content scrolled under it, keep the highlight on a piece in view (the nearest one), so
-- A never presses something you can't see.
local function keepInView(st)
  local cur, sc = st.focus, st.opts.scroll
  if not (cur and sc) then return end
  local okOff, off = pcall(sc.GetVerticalScroll, sc)
  off = okOff and tonumber(off) or 0
  local okH, visible = pcall(sc.GetHeight, sc)
  visible = (okH and tonumber(visible) and visible > 0) and visible or 480
  if not cur.fixed and cur.y >= off and cur.y <= off + visible then return end
  local best, bestD
  for _, it in ipairs(list(st)) do
    if not it.fixed and it.y >= off and it.y <= off + visible then
      local d = math.abs(it.y - cur.y)
      if not best or d < bestD then best, bestD = it, d end
    end
  end
  if best then focusOn(st, best) end
end

-- The right stick scrolls while it's tilted.
local driver = CreateFrame("Frame")
local function stickUpdate(_, elapsed)
  local st = active and states[active]
  local sc = st and st.stickY and math.abs(st.stickY) > 0.2 and st.opts.scroll
  if not sc or inCombat() then driver:SetScript("OnUpdate", nil); return end
  local ok, off = pcall(sc.GetVerticalScroll, sc)
  local okR, range = pcall(sc.GetVerticalScrollRange, sc)
  off, range = (ok and tonumber(off)) or 0, (okR and tonumber(range)) or 0
  local want = math.max(0, math.min(off - st.stickY * STICK_SPEED * elapsed, range))
  if want == off then return end
  pcall(sc.SetVerticalScroll, sc, want)
  keepInView(st)
end

local function onStick(self, stick, _, y)
  if active ~= self or inCombat() then return end
  local st = states[self]
  if stick == "Right" or stick == "Camera" then
    st.stickY = tonumber(y) or 0
    if math.abs(st.stickY) > 0.2 then driver:SetScript("OnUpdate", stickUpdate) end
  end
end

local function enter(f, st)
  active, st.used = f, true
  if f.EnableGamePadStick then pcall(f.EnableGamePadStick, f, true) end
  if f.HasScript and select(2, pcall(f.HasScript, f, "OnGamePadStick")) then f:SetScript("OnGamePadStick", onStick) end
  local keep = st.keep
  st.keep = nil
  if keep then refocus(f, st, keep.x, keep.y) else refocus(f, st) end
end

local function leave(f, st)
  active = nil
  hideHighlight(f)
  st.focus, st.stickY = nil, nil
  if f.EnableGamePadStick and not inCombat() then pcall(f.EnableGamePadStick, f, false) end
  propagate(f, true)
end

-- Re-read the frame's pieces after a redraw.
function G.refresh(f)
  if active ~= f or inCombat() then return end
  local st = states[f]
  local at = st.focus
  if at then refocus(f, st, at.x, at.y) else refocus(f, st) end
end

local function pause()
  if not active then return end
  local st = states[active]
  st.keep = st.focus and { x = st.focus.x, y = st.focus.y }
  leave(active, st)
end

local function pick()
  if inCombat() then return end
  local nextFrame, order
  if G.inUse() then
    for f, st in pairs(states) do
      if st.order and (not order or st.order > order) then nextFrame, order = f, st.order end
    end
  end
  if nextFrame == active then return end
  pause()
  if nextFrame then enter(nextFrame, states[nextFrame]) end
end

-- B or Back closes. With navigation active, LB/RB switch tabs, the D-pad
-- moves and A presses. Every other button goes to the game.
local function onButton(self, button)
  if inCombat() then return end -- leave input alone in combat
  if active and active ~= self then propagate(self, true); return end
  local st = states[self]
  local close = button == "PAD2" or button == "PADBACK"
  local tab = active and st.opts.onTab and (button == "PADLSHOULDER" or button == "PADRSHOULDER")
  local dir = active and DIRS[button]
  local isPress = active and button == "PAD1"
  pcall(self.SetPropagateGamePadInput, self, not (close or tab or dir or isPress))
  if close then
    self:Hide()
  elseif tab then
    st.opts.onTab(button == "PADLSHOULDER" and -1 or 1)
  elseif dir then
    step(st, dir)
  elseif isPress then
    press(st)
  end
end

-- opts: { main, scroll, focusables, onTab }.
-- focusables() returns { { frame, x, y, fixed }, ... } at logical positions (y grows downwards).
function G.attach(f, opts)
  local st = { frame = f, opts = opts or {} }
  states[f] = st
  if opts and opts.main then main = f end
  if st.opts.scroll then
    st.opts.scroll:HookScript("OnVerticalScroll", function()
      if active == f then paintHighlight(st) end
    end)
  end
  if f.EnableGamePadButton and f.SetPropagateGamePadInput and f.HasScript
      and pcall(f.HasScript, f, "OnGamePadButtonDown")
      and pcall(f.EnableGamePadButton, f, true) and pcall(f.SetPropagateGamePadInput, f, true) then
    f:SetScript("OnGamePadButtonDown", onButton)
  end
  f:HookScript("OnShow", function(self)
    showOrder = showOrder + 1
    states[self].order = showOrder
    pick()
  end)
  f:HookScript("OnHide", function(self)
    local st = states[self]
    st.order, st.keep = nil, nil
    if self == active then
      leave(self, st)
      pick()
    else
      propagate(self, true)
    end
  end)
end

function G.debugLines()
  local st = main and states[main]
  if active then return { "controller: Codex navigation" } end
  if st and st.used and not shown(main) then
    return { "controller: Codex navigation (when the Codex was last open)" }
  end
  return { "controller: not in use" }
end

-- Release the controller on entry to combat and restore the highlight after.
local events = CreateFrame("Frame")
for _, ev in ipairs({ "GAME_PAD_ACTIVE_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
  pcall(events.RegisterEvent, events, ev)
end
events:SetScript("OnEvent", function(_, event)
  if event == "PLAYER_REGEN_DISABLED" then
    pause()
  else
    pick()
  end
end)
