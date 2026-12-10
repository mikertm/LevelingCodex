-- Controller navigation for the Codex's own windows. Local by default: an earlier Codex that joined
-- Forever's frame manager got its actions blocked. Settings > Helpers > CONTROLLER (db.padCycle) hands
-- the windows to Blizzard's L2/R2 cycle instead (GamepadNative.lua), and this navigation steps aside.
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
local GOLD = { 1, 0.82, 0 } -- fallback when the theme has no gold
local MOVED = 8             -- cursor pixels that count as using the mouse again
local STICK_SPEED = 600     -- pixels a second at full tilt

local function inCombat() return InCombatLockdown and InCombatLockdown() end
-- With Settings > Helpers > CONTROLLER on, Blizzard's own window cycle runs the Codex's windows
-- (GamepadNative.lua) and this file's navigation steps aside.
local function native()
  local N = ns.padNative
  return N ~= nil and N.on()
end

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

-- The outline shows only while the controller is what you're using: the game says so
-- (IsUsingGamepad), or a pad button was pressed since the mouse last moved. Forever's controller
-- UI can be on while you play with the mouse, and a gold box then sat on whatever was first.
local padLive = false
local cursorAt
local function usingPad()
  if type(IsUsingGamepad) ~= "function" then return false end
  local ok, on = pcall(IsUsingGamepad)
  return ok and on and true or false
end
function G.visible() return padLive or usingPad() end

-- Only when it changes: every press of every pad button reaches a shown Codex window, and the game's
-- own input handling runs right after.
local propagating = setmetatable({}, { __mode = "k" })
local function propagate(f, on)
  if propagating[f] == on or not f.SetPropagateGamePadInput or inCombat() then return end
  if pcall(f.SetPropagateGamePadInput, f, on) then propagating[f] = on end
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

-- A soft gold frame that suits the book and the cards: a thin line, a faint glow outside it and a
-- light wash inside, in the theme's gold.
local function makeHighlight()
  local h = CreateFrame("Frame", "LevelingCodexPadFocus", UIParent)
  h:EnableMouse(false)
  h.edges, h.glow = {}, {}
  local function ring(list, layer, size, out)
    for i = 1, 4 do list[i] = h:CreateTexture(nil, layer) end
    local e = list
    e[1]:SetPoint("BOTTOMLEFT", h, "TOPLEFT", -out, out - size); e[1]:SetPoint("BOTTOMRIGHT", h, "TOPRIGHT", out, out - size); e[1]:SetHeight(size)
    e[2]:SetPoint("TOPLEFT", h, "BOTTOMLEFT", -out, size - out); e[2]:SetPoint("TOPRIGHT", h, "BOTTOMRIGHT", out, size - out); e[2]:SetHeight(size)
    e[3]:SetPoint("TOPRIGHT", h, "TOPLEFT", size - out, out - size); e[3]:SetPoint("BOTTOMRIGHT", h, "BOTTOMLEFT", size - out, size - out); e[3]:SetWidth(size)
    e[4]:SetPoint("TOPLEFT", h, "TOPRIGHT", out - size, out - size); e[4]:SetPoint("BOTTOMLEFT", h, "BOTTOMRIGHT", out - size, size - out); e[4]:SetWidth(size)
  end
  ring(h.edges, "OVERLAY", 1, 0)
  ring(h.glow, "ARTWORK", 3, 3)
  h.wash = h:CreateTexture(nil, "BACKGROUND")
  h.wash:SetAllPoints()
  h:Hide()
  return h
end

local function tint(h)
  local C = ns.C or {}
  local g = type(C.gold) == "table" and C.gold or GOLD
  for _, t in ipairs(h.edges) do t:SetColorTexture(g[1], g[2], g[3], 0.85) end
  for _, t in ipairs(h.glow) do t:SetColorTexture(g[1], g[2], g[3], 0.22) end
  h.wash:SetColorTexture(g[1], g[2], g[3], 0.07)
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
  if not G.visible() then
    if highlight:IsShown() then tooltip(target, false) end
    highlight:Hide()
    return
  end
  tint(highlight)
  highlight:ClearAllPoints()
  highlight:SetPoint("TOPLEFT", target, "TOPLEFT", left, top)
  highlight:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", right, bottom)
  if not highlight:IsShown() then
    highlight:Show()
    if type(GetCursorPosition) == "function" then cursorAt = { GetCursorPosition() } end
  end
end

local function focusOn(st, item)
  local old = highlight and highlight.target
  if old and old ~= item.frame then tooltip(old, false) end
  st.focus = item
  highlight = highlight or makeHighlight()
  -- only while the controller is in use: with the mouse, a redraw (a click on a row) jumped the
  -- page back to the first piece at the top (Item Book, 2026-12-07)
  if G.visible() then scrollTo(st, item) end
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
local WHEEL_GAP = 0.15 -- seconds between wheel steps while the stick is held (paged lists)
local function stickUpdate(_, elapsed)
  local st = active and states[active]
  local tilted = st and st.stickY and math.abs(st.stickY) > 0.2
  if tilted and not st.opts.scroll and st.opts.wheel and not inCombat() then
    st.wheelWait = (st.wheelWait or 0) - (elapsed or 0)
    if st.wheelWait <= 0 then
      st.wheelWait = WHEEL_GAP
      pcall(st.opts.wheel, st.stickY > 0 and 1 or -1)
      G.refresh(active)
    end
    return
  end
  local sc = tilted and st.opts.scroll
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

local function wantsStick(st) return st.opts.scroll or st.opts.wheel end

local function enter(f, st)
  active, st.used = f, true
  -- a frame you call up yourself (the step window) takes the pad's buttons only while you're in it:
  -- one that kept them while you played froze Forever's controller
  if st.opts.manual and f.EnableGamePadButton then
    pcall(f.EnableGamePadButton, f, true)
    propagate(f, true)
  end
  if wantsStick(st) then
    if f.EnableGamePadStick then pcall(f.EnableGamePadStick, f, true) end
    if f.HasScript and select(2, pcall(f.HasScript, f, "OnGamePadStick")) then f:SetScript("OnGamePadStick", onStick) end
  end
  local keep = st.keep
  st.keep = nil
  if keep then refocus(f, st, keep.x, keep.y) else refocus(f, st) end
end

local function leave(f, st)
  active = nil
  if not inCombat() then padLive = false end
  hideHighlight(f)
  st.focus, st.stickY = nil, nil
  if wantsStick(st) and f.EnableGamePadStick and not inCombat() then pcall(f.EnableGamePadStick, f, false) end
  propagate(f, true)
  if st.opts.manual then
    st.engaged = nil
    if f.EnableGamePadButton and not inCombat() then pcall(f.EnableGamePadButton, f, false) end
  end
end

-- Re-read the frame's pieces after a redraw.
function G.refresh(f)
  if ns.padNative then ns.padNative.refresh(f) end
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
  if native() then pause(); return end
  local nextFrame, order
  local pad = G.inUse()
  for f, st in pairs(states) do
    local can = st.order and (st.opts.manual and st.engaged or (pad and not st.opts.manual))
    if can and (not order or st.order > order) then nextFrame, order = f, st.order end
  end
  if nextFrame == active then return end
  pause()
  if nextFrame then enter(nextFrame, states[nextFrame]) end
end

-- B or Back closes. With navigation active, LB/RB switch tabs, the D-pad
-- moves and A presses. Every other button goes to the game.
local function onButton(self, button)
  if inCombat() then return end -- leave input alone in combat
  if native() then propagate(self, true); return end
  if active and active ~= self then propagate(self, true); return end
  local st = states[self]
  local close = button == "PAD2" or button == "PADBACK"
  local tab = active and st.opts.onTab and (button == "PADLSHOULDER" or button == "PADRSHOULDER")
  local dir = active and DIRS[button]
  local isPress = active and button == "PAD1"
  propagate(self, not (close or tab or dir or isPress))
  -- the first D-pad or A press while the outline is hidden only shows it where focus is
  local hidden = active and not G.visible()
  if active then padLive = true end
  if hidden and (dir or isPress) then
    local was = highlight and highlight:IsShown()
    if st.focus then scrollTo(st, st.focus) end
    paintHighlight(st)
    if not was and highlight and highlight:IsShown() then tooltip(highlight.target, true) end
    return
  end
  if close then
    if st.opts.onClose then pcall(st.opts.onClose, self)
    elseif st.opts.manual then leave(self, st); pick()
    else self:Hide() end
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
      and pcall(f.EnableGamePadButton, f, not st.opts.manual and not native()) and pcall(f.SetPropagateGamePadInput, f, true) then
    propagating[f] = true
    f:SetScript("OnGamePadButtonDown", onButton)
  end
  if ns.padNative then ns.padNative.add(f, st.opts.manual and "side" or "window", st.opts.onClose) end
  f:HookScript("OnShow", function(self)
    showOrder = showOrder + 1
    states[self].order = showOrder
    pick()
  end)
  f:HookScript("OnHide", function(self)
    local st = states[self]
    st.order, st.keep, st.engaged = nil, nil, nil
    if self == active then
      leave(self, st)
      pick()
    else
      propagate(self, true)
    end
  end)
end

-- A manual frame (the step window): call it up with a key binding, leave it with B, the binding
-- again or combat. -> true when it took the controller.
function G.engage(f)
  if native() then return ns.padNative.enter(f) end
  local st = states[f]
  if not st or inCombat() or not shown(f) then return false end
  st.engaged = true
  showOrder = showOrder + 1
  st.order = showOrder
  padLive = true
  pick()
  return active == f
end

function G.release(f)
  local st = states[f]
  if not st or active ~= f then
    if st then st.engaged = nil end
    return
  end
  leave(f, st)
  pick()
end

function G.toggle(f)
  if native() then return ns.padNative.enter(f) end
  if active == f then G.release(f); return false end
  return G.engage(f)
end

function G.isActive(f) return f ~= nil and active == f end

-- Every shown, clickable piece under f (buttons, check boxes, edit boxes), at its place in f, for a
-- frame without a scroll frame. skip(piece) or piece.padSkip leaves one out; a frame with padSkipAll
-- leaves out everything under it (a ticker that keeps moving).
function G.autoFocusables(f, skip)
  return function()
    local out = {}
    local fl, ft = f:GetLeft(), f:GetTop()
    local fs = f.GetEffectiveScale and f:GetEffectiveScale() or 1
    if not (fl and ft) or not fs or fs <= 0 then return out end
    local seen = 0
    local function walk(parent, depth)
      local ok, kids = pcall(function() return { parent:GetChildren() } end)
      if not ok then return end
      for _, k in ipairs(kids) do
        seen = seen + 1
        if seen > 3000 then return end
        if shown(k) and not k.padSkipAll and not (skip and skip(k)) then
          local kind = k.GetObjectType and k:GetObjectType()
          local clickable = (kind == "Button" or kind == "CheckButton") and k.GetScript
            and (k:GetScript("OnClick") ~= nil) and not k.padSkip
          local edit = kind == "EditBox" and not k.padSkip
          if clickable or edit then
            local mouseOk = true
            if k.IsMouseEnabled then
              local okM, on = pcall(k.IsMouseEnabled, k)
              mouseOk = not okM or on
            end
            local l, b, r, t = k:GetLeft(), k:GetBottom(), k:GetRight(), k:GetTop()
            if mouseOk and l and b and r and t and r > l and t > b then
              local ks = k.GetEffectiveScale and k:GetEffectiveScale() or fs
              local x = ((l + r) / 2 * ks - fl * fs) / fs
              local y = (ft * fs - (t + b) / 2 * ks) / fs
              out[#out + 1] = { frame = k, x = x, y = y, fixed = true }
            end
          end
          if depth < 8 then walk(k, depth + 1) end
        end
      end
    end
    walk(f, 1)
    -- No usable layout (every piece at one spot: a client that hasn't laid the frame out yet): place
    -- them from their anchors instead (a piece's own padX/padY wins).
    local sameX, sameY = #out > 1, #out > 1
    for i = 2, #out do
      if out[i].x ~= out[1].x then sameX = false end
      if out[i].y ~= out[1].y then sameY = false end
    end
    local same = sameX or sameY
    for _, it in ipairs(out) do
      if it.frame.padX and it.frame.padY then it.x, it.y = it.frame.padX, it.frame.padY
      elseif same then
        local x, y = G.anchorSpot(it.frame, f)
        if x then it.x, it.y = x, y end
      end
    end
    return out
  end
end

-- Where a piece sits in f from its anchor chain (its centre, y down), or nil.
local FX = { LEFT = 0, TOPLEFT = 0, BOTTOMLEFT = 0, RIGHT = 1, TOPRIGHT = 1, BOTTOMRIGHT = 1 }
local FY = { TOP = 0, TOPLEFT = 0, TOPRIGHT = 0, BOTTOM = 1, BOTTOMLEFT = 1, BOTTOMRIGHT = 1 }
local function size(fr)
  local okW, w = pcall(fr.GetWidth, fr)
  local okH, h = pcall(fr.GetHeight, fr)
  return okW and tonumber(w) or 0, okH and tonumber(h) or 0
end
function G.anchorSpot(k, f)
  local function topLeft(fr, hops)
    if fr == f then return 0, 0 end
    if hops > 8 or not fr.GetPoint then return end
    local ok, point, rel, relPoint, x, y = pcall(fr.GetPoint, fr, 1)
    if not ok or not point then return end
    if type(rel) == "string" then rel = _G[rel] end
    rel = rel or (fr.GetParent and fr:GetParent())
    if not rel then return end
    local rl, rt = topLeft(rel, hops + 1)
    if not rl then return end
    local rw, rh = size(rel)
    local w, h = size(fr)
    relPoint = relPoint or point
    local ax = rl + (FX[relPoint] or 0.5) * rw + (tonumber(x) or 0)
    local ay = rt + (FY[relPoint] or 0.5) * rh - (tonumber(y) or 0)
    return ax - (FX[point] or 0.5) * w, ay - (FY[point] or 0.5) * h
  end
  local l, t = topLeft(k, 0)
  if not l then return end
  local w, h = size(k)
  return l + w / 2, t + h / 2
end

-- The setting or the interface style changed: the pad's buttons go to whichever navigation runs.
function G.nativeChanged()
  if inCombat() then return end
  local on = native()
  if on then pause() end
  for f, st in pairs(states) do
    if f.EnableGamePadButton then pcall(f.EnableGamePadButton, f, not on and not st.opts.manual) end
    propagate(f, true)
  end
  if not on then pick() end
end

local function debugLinesLocal()
  local st = main and states[main]
  if active then
    local name = active.GetName and active:GetName()
    return { "controller: Codex navigation" .. (name and active ~= main and (" in " .. name) or "") }
  end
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
function G.debugLines()
  local out = debugLinesLocal()
  if ns.padNative then
    if native() then out = { "controller: Blizzard's window cycle runs the Codex windows" } end
    for _, l in ipairs(ns.padNative.debugLines()) do out[#out + 1] = l end
  end
  return out
end

if ns.perfWatch then ns.perfWatch(events, "Gamepad.lua") end
events:SetScript("OnEvent", function(_, event, a1)
  if event == "GAME_PAD_ACTIVE_CHANGED" then
    padLive = a1 == true
    if active and states[active] and not inCombat() then
      local st = states[active]
      if padLive and highlight and st.focus then highlight.target = st.focus.frame end
      paintHighlight(st)
    end
  end
  if event == "PLAYER_REGEN_DISABLED" then
    pause()
  else
    pick()
  end
end)

-- Moving the mouse hides the outline again (the focus stays, for the next pad press).
local watch, since = CreateFrame("Frame"), 0
watch:SetScript("OnUpdate", function(_, elapsed)
  since = since + (elapsed or 0)
  if since < 0.2 then return end
  since = 0
  if not (highlight and highlight:IsShown() and padLive) or usingPad() or type(GetCursorPosition) ~= "function" then return end
  local x, y = GetCursorPosition()
  if not (x and y and cursorAt and cursorAt[1]) then cursorAt = { x, y }; return end
  if math.abs(x - cursorAt[1]) + math.abs(y - cursorAt[2]) > MOVED then
    padLive = false
    tooltip(highlight.target, false)
    highlight:Hide()
  end
end)
