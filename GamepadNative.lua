-- Forever's own controller window cycle (L2/R2 "Previous/Next Frame", the Focus/Unfocus Interface
-- button, the D-pad cursor and A/X to press): the Codex's windows join Blizzard's window list
-- (GamepadMode.FrameControlsManager) while Settings > Helpers > CONTROLLER "Join the controller's
-- window cycle" is on (db.padCycle, off by default: an earlier Codex joined this list and the game
-- blocked its actions; Blizzard has since wrapped FrameShown/FrameHidden so an add-on's call runs
-- through its secure helper, untried in game, 2026-12-09).
--
-- Rules (Blizzard_GamepadSharedUtility/FrameControlsManager.lua, Blizzard_GamepadSmartNavigation):
-- only the wrapped calls (FrameShown, FrameHidden, SmartNavigation:RefreshButtonGroups and
-- RemovePanelInfo), never SetUIFocusState/FocusFrame/ToggleUIFocus/FocusNextFrame (unwrapped: an
-- add-on's call leaves the manager's state tainted); none of the fields the manager reads off a frame
-- (skipGamepadAutoFocus, returnToPlayerControl, useCustomNavigation, ...) set on ours, only the
-- callbacks it calls through SecureCallOptionalFunction (SmartNavigationCloseHandler, FocusGamepad,
-- UnfocusGamepad); nothing in combat (the calls are refused there with a blocked message), so every
-- window leaves the list as combat starts; no hooks on the manager. Reads of its fields
-- (isUIFocused, focusedFrame, shownFrames) from our own OnUpdate are fine.
--
-- Two kinds of window:
-- "window" (the Codex window, the copy box, the auction pages, the route and Find menus): joins and
--   takes the focus when it opens, leaves when it hides; B hides it.
-- "side" (the step window, the auction tab strip): on screen while you play, so it never joins while
--   the interface is unfocused (a FrameShown then focuses the interface and takes the controller from
--   the game). It joins quietly (FrameShown(f, false, false)) once the interface is focused, so L2/R2
--   reaches it from any open window and Focus Interface lands there after; the key binding brings
--   the focus into it at once; B takes it out of the list, which hands the controller back to the
--   game when nothing else is open.

local _, ns = ...

local N = {}
ns.padNative = N

local recs, order = {}, {} -- frame -> { frame, kind, onClose, registered, focused, dirty, focusNext, leaveNext, left }
local fight = false        -- between PLAYER_REGEN_DISABLED and PLAYER_REGEN_ENABLED
local lastFocus            -- the window Blizzard's focus was on last frame (nil = the game)
local busy = 0             -- our own manager calls under way (their focus moves are ours)
N.stats = { joins = 0, leaves = 0, refused = 0, last = nil }

local function mgr()
  local G = type(GamepadMode) == "table" and GamepadMode or nil
  local m = G and G.FrameControlsManager
  return type(m) == "table" and m or nil
end

-- Blizzard's window cycle exists on this client.
function N.available()
  local m = mgr()
  return m ~= nil and type(m.FrameShown) == "function" and type(m.FrameHidden) == "function"
    and type(SmartNavigation) == "table" and type(InputUtil) == "table"
    and type(InputUtil.IsGamepadUIEnabled) == "function"
end

function N.uiStyle()
  if not N.available() then return false end
  local ok, on = pcall(InputUtil.IsGamepadUIEnabled)
  return ok and on and true or false
end

function N.wanted() return ns.db().padCycle == true end

-- The Codex's windows are in Blizzard's cycle (else Gamepad.lua's own navigation runs).
function N.on() return N.wanted() and N.uiStyle() end

local function restricted()
  if fight or (InCombatLockdown and InCombatLockdown()) then return true end
  local R = C_RestrictedActions
  local E = type(Enum) == "table" and Enum.AddOnRestrictionType
  if type(R) == "table" and type(R.IsAddOnRestrictionActive) == "function" and type(E) == "table" and E.Combat ~= nil then
    local ok, v = pcall(R.IsAddOnRestrictionActive, E.Combat)
    if ok and v then return true end
  end
  return false
end
N.restricted = restricted

local function shown(f)
  local ok, v = pcall(f.IsShown, f)
  return ok and v and true or false
end

local function uiFocused()
  local m = mgr()
  return m ~= nil and m.isUIFocused == true
end

local function call(what, f, ...)
  local m = mgr()
  if not m or restricted() then return false end
  busy = busy + 1
  local ok, err = pcall(m[what], m, f, ...)
  busy = busy - 1
  if not ok then
    N.stats.refused = N.stats.refused + 1
    N.stats.last = what .. " refused: " .. tostring(err)
    return false
  end
  return true
end

local function join(rec, focus)
  if rec.registered then return true end
  -- a window opened from a side window (the route menu from the step window) goes back there on
  -- close; any other leaves nothing but side windows behind (see leave)
  local m = mgr()
  local from = m and m.focusedFrame
  rec.from = focus and uiFocused() and from and recs[from] and recs[from].kind == "side" and from or nil
  local ok
  if focus then ok = call("FrameShown", rec.frame) else ok = call("FrameShown", rec.frame, false, false) end
  if ok then
    rec.registered, rec.dirty = true, false
    N.stats.joins = N.stats.joins + 1
  end
  return ok
end

local function forgetPanel(f)
  local S = SmartNavigation
  if type(S) == "table" and type(S.RemovePanelInfo) == "function" and not restricted() then
    pcall(S.RemovePanelInfo, S, f)
  end
end

local function leave(rec)
  if not rec.registered then return true end
  -- going back to the side window it was opened from is wanted (see the focus guard)
  if rec.from then lastFocus = rec.from end
  if not call("FrameHidden", rec.frame) then return false end
  rec.registered, rec.focused = false, false
  N.stats.leaves = N.stats.leaves + 1
  forgetPanel(rec.frame)
  -- Blizzard focuses the first window left: when only our side windows are left (a Codex window
  -- closed over the step window), they leave too, so the controller goes back to the game as it
  -- would without them
  local m = mgr()
  if rec.kind == "window" and not rec.from and m and uiFocused() and type(m.shownFrames) == "table" then
    local list, onlySide = m.shownFrames, true
    for _, f in ipairs(list) do
      if not (recs[f] and recs[f].kind == "side") then onlySide = false end
    end
    if onlySide and #list > 0 then
      for _, f in ipairs({ unpack(list) }) do leave(recs[f]) end
    end
  end
  -- Blizzard moved the focus while our own call ran (the guard waits for that): check it now
  local cur = m and m.isUIFocused == true and m.focusedFrame
  local crec = cur and recs[cur]
  if crec and crec ~= rec and N.unwanted and N.unwanted(crec) then leave(crec) end
  rec.from = nil
  return true
end

-- Every window out of the list (combat coming, the setting turned off).
function N.leaveAll()
  for _, rec in ipairs(order) do leave(rec) end
end

-- Focus guard (Michael, 2026-12-09): closing a window hands Blizzard's focus to the first one left
-- in the list, which was often the step window. A side window only keeps the focus when you moved
-- into it (L2/R2, the binding, back from a menu it opened): when the window that had the focus is
-- gone from the list, the side window steps out at once (the game gets the controller back when
-- nothing else is open) and rejoins quietly while another window is focused.
local function unwanted(rec)
  local m = mgr()
  if busy > 0 or not m or rec.kind ~= "side" or not rec.registered then return false end
  if not lastFocus or lastFocus == rec.frame then return false end
  for _, f in ipairs(type(m.shownFrames) == "table" and m.shownFrames or {}) do
    if f == lastFocus then return false end
  end
  return true
end
N.unwanted = unwanted

-- Blizzard calls a window's FocusGamepad as it moves the focus there, before anything is drawn:
-- an unwanted focus leaves from inside that call, so the cursor never shows on the step window.
local function focused(rec)
  rec.focused = true
  -- the auction tab strip waits for the next frame (watch): Blizzard hands it the focus while the
  -- auction house closes, from inside its own navigation's hide, and a call back into the manager
  -- from there left the controller's buttons stuck (Michael, 2026-12-10)
  if rec.deferGuard then return end
  -- only when every other window left in the list is still on screen: with a hidden one listed
  -- (Blizzard's navigation moves the focus before the closing window leaves the list), leaving now
  -- makes Blizzard try that hidden window and end focused on nothing, with the buttons held
  local m = mgr()
  for _, f in ipairs(m and type(m.shownFrames) == "table" and m.shownFrames or {}) do
    if f ~= rec.frame and not shown(f) then return end
  end
  if N.on() and not restricted() and unwanted(rec) then
    N.stats.guarded = (N.stats.guarded or 0) + 1
    leave(rec)
  end
end

-- Every frame: the guard again (in case the callback came too early), then the focus as it is now.
local function watch()
  local m = mgr()
  if not m then return end
  local cur = m.isUIFocused == true and m.focusedFrame or nil
  local rec = cur and recs[cur]
  if rec and not restricted() and unwanted(rec) then leave(rec) end
  lastFocus = m.isUIFocused == true and m.focusedFrame or nil
end

-- Safety net (Michael, 2026-12-10: after closing the auction house with B every button did nothing
-- and only the sticks moved him until a reload): no window in Blizzard's list and the interface not
-- focused, yet its navigation still holds the D-pad and buttons (SmartNavigation's binding on, or its
-- cursor still shown). Left like that for half a second, a window of ours joins and leaves at once
-- through the wrapped calls: the leaving of the last window is what turns that navigation off.
local stuckSince
local resetFrame
local function popups()
  local P = type(GamepadMode) == "table" and GamepadMode.PopupHandler
  local list = type(P) == "table" and P.visiblePopups
  return type(list) == "table" and #list or 0
end
-- The interface focused on nothing (or on a hidden window) with only our side windows listed:
-- Blizzard's catcher keeps the D-pad and buttons, and no window takes them.
local function focusLost(m)
  if m.isUIFocused ~= true or type(m.shownFrames) ~= "table" or #m.shownFrames == 0 or popups() > 0 then return false end
  local f = m.focusedFrame
  if f and shown(f) then return false end
  for _, x in ipairs(m.shownFrames) do
    if not (recs[x] and recs[x].kind == "side") then return false end
  end
  return true
end
local function navStuck(m)
  local S = SmartNavigation
  if focusLost(m) then return true end
  if type(S) ~= "table" or m.isUIFocused == true then return false end
  if type(m.shownFrames) ~= "table" or #m.shownFrames > 0 or popups() > 0 then return false end
  local ok, vis = pcall(S.IsShown, S)
  return S.bindingActive == true or (ok and vis == true)
end
N.navStuck = function() local m = mgr(); return m ~= nil and navStuck(m) end
local function recover()
  resetFrame = resetFrame or CreateFrame("Frame", "LevelingCodexPadReset", UIParent)
  resetFrame:SetSize(1, 1)
  resetFrame:ClearAllPoints()
  resetFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  resetFrame:Show()
  if call("FrameShown", resetFrame) then call("FrameHidden", resetFrame) end
  forgetPanel(resetFrame)
  resetFrame:Hide()
  N.stats.recovered = (N.stats.recovered or 0) + 1
end
local function checkStuck()
  local m = mgr()
  if not m or not navStuck(m) then stuckSince = nil; return end
  local now = GetTime()
  if not stuckSince then stuckSince = now; return end
  if now - stuckSince >= 0.5 then
    stuckSince = nil
    if focusLost(m) then
      -- our side windows out: the last one leaving unfocuses the interface
      for _, f in ipairs({ unpack(m.shownFrames) }) do
        local rec = recs[f]
        if rec and leave(rec) then rec.left = true end
      end
      N.stats.recovered = (N.stats.recovered or 0) + 1
    else
      recover()
    end
  end
end

local driver = CreateFrame("Frame")
local since = 0
local function tick()
  if not N.on() then
    -- turned off (or the mouse style: Blizzard forgets its list then)
    if not N.uiStyle() then
      for _, rec in ipairs(order) do rec.registered, rec.focused = false, false end
    elseif not restricted() then
      N.leaveAll()
    end
    return
  end
  if restricted() then return end
  checkStuck()
  local m = mgr()
  for _, rec in ipairs(order) do
    local f = rec.frame
    local open = shown(f)
    if rec.leaveNext then
      rec.leaveNext = nil
      if leave(rec) and rec.kind == "side" then rec.left = true end
    elseif rec.closeNext then
      rec.closeNext = nil
      if rec.onClose then pcall(rec.onClose, f) else pcall(f.Hide, f) end
      open = shown(f)
    end
    if not open then
      rec.focusNext, rec.left = nil, nil
      leave(rec)
    elseif rec.focusNext then
      rec.focusNext = nil
      if rec.registered then leave(rec) end
      join(rec, true)
    elseif not rec.registered then
      -- a side window (and a window left open through combat) joins only while the interface is
      -- already focused: it never takes the controller from the game by itself
      if rec.left and not uiFocused() then rec.left = nil end
      if not rec.left and uiFocused() then join(rec, false) end
    elseif rec.dirty and m and m.focusedFrame == f and uiFocused() then
      rec.dirty = false
      local S = SmartNavigation
      if type(S.RefreshButtonGroups) == "function" then pcall(S.RefreshButtonGroups, S, f) end
    end
  end
end
driver:SetScript("OnUpdate", function(_, elapsed)
  if #order > 0 and N.on() then watch() end
  since = since + (tonumber(elapsed) or 0)
  if since < 0.1 or #order == 0 then return end
  since = 0
  tick()
end)
N.tick = tick

-- kind: "window" or "side"; onClose(f) is what B does on a window (else it hides).
-- opts.deferGuard: the focus guard waits for the next frame (see focused).
function N.add(f, kind, onClose, opts)
  if not f or recs[f] then return end
  local rec = { frame = f, kind = kind == "side" and "side" or "window", onClose = onClose,
    deferGuard = type(opts) == "table" and opts.deferGuard or nil }
  recs[f] = rec
  order[#order + 1] = rec
  -- what Blizzard calls on a window in its list, through SecureCallOptionalFunction
  f.SmartNavigationCloseHandler = function()
    if rec.kind == "side" then rec.leaveNext = true else rec.closeNext = true end
    return true
  end
  f.FocusGamepad = function() focused(rec) end
  f.UnfocusGamepad = function() rec.focused = false end
  if rec.kind == "window" and f.HookScript then
    f:HookScript("OnShow", function() if N.on() then rec.focusNext = true end end)
  end
end

function N.has(f) return f ~= nil and recs[f] ~= nil end
function N.registered(f) local rec = f and recs[f]; return rec ~= nil and rec.registered end

-- After a redraw: the cursor's buttons are read again (only while that window has the focus).
function N.refresh(f)
  local rec = f and recs[f]
  if rec and rec.registered then rec.dirty = true end
end

-- The key binding: the focus into this window now. -> true when it went in.
function N.enter(f)
  local rec = f and recs[f]
  if not rec or not N.on() or not shown(f) then return false end
  if restricted() then
    ns.say("the controller can go into Codex windows after combat.")
    return false
  end
  rec.left = nil
  if rec.registered then leave(rec) end
  local ok = join(rec, true)
  if ok then lastFocus = f end
  return ok
end

-- Settings: turn it on or off.
function N.set(on)
  ns.db().padCycle = on and true or nil
  if not on and not restricted() then N.leaveAll() end
  if ns.gamepad and ns.gamepad.nativeChanged then ns.gamepad.nativeChanged() end
end

function N.debugLines()
  local m = mgr()
  if not N.available() then return { "controller window cycle: not on this client" } end
  local head = "controller window cycle: " .. (N.wanted() and "on" or "off (Settings > Helpers > CONTROLLER)")
    .. (N.uiStyle() and "" or ", controller interface not in use")
  local names = {}
  for _, rec in ipairs(order) do
    if rec.registered then
      local n = rec.frame.GetName and rec.frame:GetName() or "?"
      names[#names + 1] = n .. (m and m.focusedFrame == rec.frame and " (focused)" or "")
    end
  end
  local out = { head, "  in the cycle: " .. (#names > 0 and table.concat(names, ", ") or "none")
    .. "; joined " .. N.stats.joins .. ", left " .. N.stats.leaves .. ", refused " .. N.stats.refused .. ", focus handed on " .. (N.stats.guarded or 0)
    .. ", stuck buttons freed " .. (N.stats.recovered or 0) }
  if N.stats.last then out[#out + 1] = "  last refusal: " .. N.stats.last end
  return out
end

local events = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "ADDON_RESTRICTION_STATE_CHANGED",
    "INPUT_DEVICE_INTERFACE_TRANSITION" }) do
  pcall(events.RegisterEvent, events, ev)
end
if ns.perfWatch then ns.perfWatch(events, "GamepadNative.lua") end
events:SetScript("OnEvent", function(_, event, a1, a2)
  if event == "PLAYER_REGEN_DISABLED" then
    -- before the lockdown: out of the list while Blizzard still takes the call
    N.leaveAll()
    fight = true
  elseif event == "PLAYER_REGEN_ENABLED" then
    fight = false
  elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
    local E = type(Enum) == "table" and Enum or {}
    local combat = E.AddOnRestrictionType and E.AddOnRestrictionType.Combat
    local activating = E.AddOnRestrictionState and E.AddOnRestrictionState.Activating
    if a1 == combat and a2 == activating then N.leaveAll() end
  elseif event == "INPUT_DEVICE_INTERFACE_TRANSITION" then
    -- Blizzard forgets its list when the style changes
    for _, rec in ipairs(order) do rec.registered, rec.focused = false, false end
    if ns.gamepad and ns.gamepad.nativeChanged then ns.gamepad.nativeChanged() end
  end
end)
