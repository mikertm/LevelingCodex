-- NodeSparkle.lua: glints on the herb or ore vein in front of you.
-- The game has no sparkle for gathering nodes. Its soft targeting does pick one thing to interact
-- with (the "softinteract" unit) and can give it a nameplate; the Codex hangs a few glints on that
-- nameplate when it is a herb or a vein your character can gather, and hides the plate itself.
-- The kind of node comes from its cursor (Mine / Gather, "Unable..." = skill too low: grey glints).
--
-- That needs five of the game's soft targeting settings (the interact key on, icons on objects, a
-- nameplate on the soft target, more range, all around you). Their old values are kept in
-- db.nodeCVars and put back when this is turned off, and at logout (so the saved game settings
-- hold yours), then set again at the next login.
-- Safe self-cast: with soft targeting on, a spell cast with no target can land on the player or
-- NPC it picked. So it is paused (SoftTargetInteract 0) in combat and, if you hadn't turned the
-- interact key on yourself, while it has picked a living player or NPC that offers no service,
-- until you have moved a few yards.
-- Secret values: every answer about another unit or frame is checked with issecretvalue before
-- it is compared (a secret boolean compared with == throws: ForeverLootSparkles_Coloring issue 5).
-- No setting is written while an NPC, mail or auction window is open: each write runs the game's
-- CVAR_UPDATE handlers with the Codex's taint.
-- Off switch: Settings > Helpers > QUEST OBJECTS AND NPCS (db.noNodeSparkle). Stays off while
-- ForeverLootSparkles_Coloring or Lueur is loaded (they do the same with the same settings).

local _, ns = ...

local N = {}
ns.nodeSparkle = N

local SOFT = "softinteract"
local GLINT_ART = "Interface\\Cooldown\\star4"
local GLOW_ART = { "Interface\\GLUES\\Models\\UI_Draenei\\GenericGlow64", "Interface\\Cooldown\\starburst" }
local GLINTS = 12
local OFFSET_Y = -45     -- from the nameplate down to the node (pixels)
local SPREAD = 64        -- radius the glints appear in (pixels)
local GLINT_MIN, GLINT_MAX = 30, 58
local GLOW_SIZE = 150    -- the soft light under the glints (pixels), breathing 85-115%
local POLL = 0.15
N.RESUME_YARDS = 5
N.RESUME_WAIT = 3
N.STALE_WINDOW = 30 -- seconds: an NPC window whose close event never came stops counting
N.RECHECK = 3   -- seconds: settings the game put back (the controller's own soft targeting) are set again
N.CHECKS = { 3, 10, 30, 60 } -- seconds after login: settings the server syncs late can undo ours

local COLORS = { herb = { 0.3, 1, 0.35 }, ore = { 1, 0.62, 0.15 } }
local GREY = { 0.6, 0.6, 0.6 }

-- name -> the value the Codex wants (nil = only remembered: the nameplate switch is set per node)
local WANT = {
  SoftTargetInteract = "3",
  SoftTargetIconGameObject = "1",
  SoftTargetInteractRange = "60",
  SoftTargetInteractArc = "2",
  SoftTargetInteractOnlyInRange = "0",
  SoftTargetNameplateInteract = false,
}
-- name -> raised to at least this (a player's higher value stays): objects farther away than
-- nameplateGameObjectMaxDistance get no nameplate, so nothing to hang the glints on.
local AT_LEAST = { nameplateGameObjectMaxDistance = 60 }
local ORDER = { "SoftTargetInteract", "SoftTargetIconGameObject", "SoftTargetInteractRange",
  "SoftTargetInteractArc", "SoftTargetInteractOnlyInRange", "SoftTargetNameplateInteract",
  "nameplateGameObjectMaxDistance" }

-- Rank spells: Apprentice to Artisan.
local PROFESSION = {
  herb = { 2366, 2368, 3570, 11993 },
  ore = { 2575, 2576, 3564, 10248 },
}

local WINDOWS = { "AuctionHouseFrame", "AuctionFrame", "MerchantFrame", "MailFrame", "BankFrame", "GossipFrame",
  "QuestFrame", "TaxiFrame", "ClassTrainerFrame", "TradeFrame", "PetStableFrame", "GuildRegistrarFrame", "TabardFrame" }

local ready, applied, paused, pausedAt, pausedY, pausedX, pendingCombat
local gate         -- the nameplate switch as last written (nil = write it again)
local interacting = {}
local plates = {}  -- nameplateN tokens shown now
local sparkle = { glints = {} }
local veiled       -- { frame, alpha } of the plate content hidden under the glints
local last = { what = "not started" }

local function secret(v) return issecretvalue ~= nil and issecretvalue(v) end
-- A call about another unit or frame: nil when it fails or the answer is a secret value.
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, v = pcall(fn, ...)
  if not ok or secret(v) then return nil end
  return v
end

local function getCVar(name)
  local v = C_CVar and ask(C_CVar.GetCVar, name)
  if v == nil then v = ask(GetCVar, name) end
  if v ~= nil then v = tostring(v) end
  return v
end

local function windowOpen()
  if next(interacting) then
    -- walking away can skip the HIDE event: an old entry with nobody to talk to is gone
    local now = GetTime()
    if ask(UnitExists, "npc") then return true end
    for k, at in pairs(interacting) do
      if now - at > N.STALE_WINDOW then interacting[k] = nil end
    end
    if next(interacting) then return true end
  end
  for _, name in ipairs(WINDOWS) do
    local f = _G[name]
    if type(f) == "table" and f.IsShown and ask(f.IsShown, f) == true then return true end
  end
  return false
end

-- Only a setting this client knows, only on a change, never in combat or with an NPC window open.
local function setCVar(name, value)
  value = tostring(value)
  local now = getCVar(name)
  if now == nil or now == value then return end
  if ask(InCombatLockdown) or windowOpen() then return end
  if C_CVar and C_CVar.SetCVar then ask(C_CVar.SetCVar, name, value) else ask(SetCVar, name, value) end
end

local function conflict()
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  for _, name in ipairs({ "ForeverLootSparkles_Coloring", "Lueur" }) do
    if ask(loaded, name) then return name end
  end
end

-- Can this client do it at all, and is it wanted?
local function supported()
  return C_NamePlate and C_NamePlate.GetNamePlateForUnit and SetUnitCursorTexture and UnitIsGameObject
    and getCVar("SoftTargetInteract") ~= nil
end
local function wanted()
  return not ns.db().noNodeSparkle and supported() and not conflict()
end

local function knows(kind)
  local list = PROFESSION[kind]
  if not list then return false end
  if not IsPlayerSpell then return true end
  for _, id in ipairs(list) do
    if ask(IsPlayerSpell, id) == true then return true end
  end
  return false
end

-- The interact key was the player's own before the Codex touched it.
local function ownInteractKey()
  local saved = ns.db().nodeCVars
  local v = saved and saved.SoftTargetInteract
  if v == nil then v = ns.db().nodePaused or getCVar("SoftTargetInteract") end
  return v ~= nil and v ~= "0"
end

local function setGate(open)
  if gate == open and getCVar("SoftTargetNameplateInteract") == (open and "1" or "0") then return end
  if ask(InCombatLockdown) or windowOpen() then return end
  gate = open
  setCVar("SoftTargetNameplateInteract", open and "1" or "0")
end

local function apply()
  if ask(InCombatLockdown) or windowOpen() then pendingCombat = "apply"; return end
  local db = ns.db()
  db.nodeCVars = db.nodeCVars or {}
  for _, name in ipairs(ORDER) do
    if db.nodeCVars[name] == nil then db.nodeCVars[name] = getCVar(name) or false end
  end
  if not paused then
    for _, name in ipairs(ORDER) do
      if WANT[name] then setCVar(name, WANT[name]) end
      local least = AT_LEAST[name]
      local now = least and tonumber(getCVar(name))
      if now and now < least then setCVar(name, least) end
    end
  end
  applied, gate = true, nil
end

-- The names whose value isn't the Codex's (the game's controller settings can put theirs back).
local function drifted()
  local off = {}
  for _, name in ipairs(ORDER) do
    local want, now = WANT[name], getCVar(name)
    if now ~= nil then
      if want and now ~= want and not (paused and name == "SoftTargetInteract") then off[#off + 1] = name end
      local least = AT_LEAST[name]
      if least and (tonumber(now) or 0) < least then off[#off + 1] = name end
    end
  end
  return off
end
N.drifted = drifted

local lastRecheck = 0
local function recheck(now)
  now = now or GetTime()
  if now - lastRecheck < N.RECHECK then return end
  lastRecheck = now
  local off = drifted()
  if #off == 0 then return end
  last.reapplied = (last.reapplied or 0) + 1
  last.putBack = table.concat(off, ", "):gsub("SoftTarget", "")
  apply()
  local still = drifted()
  last.refused = #still > 0 and table.concat(still, ", "):gsub("SoftTarget", "") or nil
end

local function restore()
  if ask(InCombatLockdown) or windowOpen() then pendingCombat = "restore"; return end
  local db = ns.db()
  if db.nodeCVars then
    for _, name in ipairs(ORDER) do
      local v = db.nodeCVars[name]
      if v then setCVar(name, v) end
    end
  end
  db.nodeCVars, db.nodePaused, paused, applied, gate = nil, nil, nil, nil, nil
end

-- Safe self-cast ------------------------------------------------------------------------------

local function position()
  local y, x = ask(UnitPosition, "player")
  if type(y) == "number" and type(x) == "number" and not secret(x) then return y, x end
end

local function pause(reason)
  if paused then
    if reason == "combat" then paused = "combat" end
    return
  end
  local now = getCVar("SoftTargetInteract")
  if now == nil or now == "0" then return end
  ns.db().nodePaused = now
  paused, pausedAt = reason, GetTime()
  pausedY, pausedX = position()
  setGate(false)
  setCVar("SoftTargetInteract", "0")
  last.paused = reason
end

local function resume()
  if not paused or ask(InCombatLockdown) or windowOpen() then return end
  local db = ns.db()
  local v = db.nodePaused
  paused, db.nodePaused, gate = nil, nil, nil
  if v and getCVar("SoftTargetInteract") == "0" then setCVar("SoftTargetInteract", v) end
end

local function movedOn()
  local waited = GetTime() - (pausedAt or 0)
  local y, x = position()
  if y and pausedY then
    local dy, dx = y - pausedY, x - pausedX
    return dy * dy + dx * dx >= N.RESUME_YARDS * N.RESUME_YARDS
  end
  return waited >= N.RESUME_WAIT
end

-- A vendor, trainer, flight master... keeps the interact key: its cursor says so.
local SERVICE = { "speak", "buy", "repair", "taxi", "trainer", "innkeeper", "mail", "directions", "quest",
  "interact", "bank", "auction", "gossip" }

local probe
local function cursorOf(unit)
  if not probe then
    probe = CreateFrame("Frame"):CreateTexture()
  end
  if not ask(SetUnitCursorTexture, probe, unit) then return nil end
  local tex = ask(probe.GetTexture, probe)
  local atlas = probe.GetAtlas and ask(probe.GetAtlas, probe)
  return tex, atlas
end

local cursorIDs
local function cursorTable()
  if cursorIDs then return cursorIDs end
  cursorIDs = {}
  if GetFileIDFromPath then
    for name, kind in pairs({ Mine = "ore", Gather = "herb" }) do
      for _, prefix in ipairs({ "", "Unable" }) do
        for _, ext in ipairs({ "", ".blp" }) do
          local id = ask(GetFileIDFromPath, "Interface\\Cursor\\" .. prefix .. name .. ext)
          if id then cursorIDs[id] = { kind, prefix ~= "" } end
        end
      end
    end
  end
  return cursorIDs
end

local function readName(text)
  if type(text) ~= "string" then return nil end
  text = text:lower()
  local grey = text:find("unable", 1, true) ~= nil
  if text:find("mine", 1, true) then return "ore", grey end
  if text:find("gather", 1, true) or text:find("herb", 1, true) then return "herb", grey end
  return nil, grey
end

-- "herb" / "ore" (nil for anything else) and whether the cursor is greyed out.
function N.classify(unit)
  local tex, atlas = cursorOf(unit)
  local known = tex and cursorTable()[tex]
  if known then return known[1], known[2] end
  local kind, grey = readName(tex)
  if not kind then kind, grey = readName(atlas) end
  return kind, grey or false
end

local function isService(unit)
  if ask(UnitIsPlayer, unit) ~= false or ask(UnitCanAttack, "player", unit) == true then return false end
  local tex, atlas = cursorOf(unit)
  for _, t in ipairs({ tex, atlas }) do
    if type(t) == "string" then
      local low = t:lower()
      for _, word in ipairs(SERVICE) do
        if low:find(word, 1, true) then return true end
      end
    end
  end
  return false
end

-- The glints ----------------------------------------------------------------------------------

local function respawn(g, now)
  local a, r = math.random() * 2 * math.pi, math.sqrt(math.random())
  g.x, g.y = math.cos(a) * r * SPREAD, math.sin(a) * r * SPREAD * 0.7
  g.born = now + math.random() * 0.4
  g.life = 0.7 + math.random() * 0.7
  g.size = GLINT_MIN + math.random() * (GLINT_MAX - GLINT_MIN)
  g.spin = (math.random() - 0.5) * 2
end

local function animate(frame)
  local now = GetTime()
  local colour = sparkle.grey and GREY or COLORS[sparkle.kind] or COLORS.herb
  local alpha = sparkle.far and 0.75 or 1
  local shown = math.min(1, (now - (sparkle.since or now)) / 0.35)
  local glow = sparkle.glow
  if glow then
    -- a slow breath, drawn from the clock
    local breath = 0.5 + 0.5 * math.cos(now * 2 * math.pi / 1.6)
    local size = GLOW_SIZE * (0.85 + 0.3 * breath)
    glow:SetSize(size, size * 0.75)
    glow:SetVertexColor(colour[1], colour[2], colour[3], alpha * shown * (0.45 + 0.35 * breath))
  end
  for _, g in ipairs(sparkle.glints) do
    local t = now - g.born
    if t >= g.life then respawn(g, now); t = now - g.born end
    -- One rise and fall of brightness per life, drawn from the clock (looping animations jump).
    local shine = t > 0 and math.sin(math.pi * t / g.life) or 0
    local tex = g.tex
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", frame, "CENTER", g.x, g.y + 14 * math.max(t, 0))
    local size = math.max(g.size * (0.4 + 0.6 * shine), 1)
    tex:SetSize(size, size)
    if tex.SetRotation then tex:SetRotation(g.spin * math.max(t, 0)) end
    tex:SetVertexColor(colour[1], colour[2], colour[3], alpha * shine * shown)
    -- The same shape blended normally under it keeps the colour on snow and sand, where the
    -- additive glint alone washes out to white.
    local tint = g.tint
    if tint then
      tint:ClearAllPoints()
      tint:SetPoint("CENTER", tex, "CENTER", 0, 0)
      tint:SetSize(size * 1.1, size * 1.1)
      if tint.SetRotation then tint:SetRotation(g.spin * math.max(t, 0)) end
      tint:SetVertexColor(colour[1], colour[2], colour[3], 0.45 * alpha * shine * shown)
    end
  end
end

local function makeSparkle()
  if sparkle.frame then return sparkle.frame end
  local f = CreateFrame("Frame", "LevelingCodexNodeSparkle", UIParent)
  f:SetSize(1, 1)
  f:Hide()
  local glow = f:CreateTexture(nil, "BACKGROUND")
  for _, art in ipairs(GLOW_ART) do
    if glow:SetTexture(art) ~= false then sparkle.glow = glow; break end
  end
  if sparkle.glow then
    glow:SetBlendMode("ADD")
    glow:SetPoint("CENTER", f, "CENTER", 0, 0)
    glow:SetVertexColor(1, 1, 1, 0)
  else
    glow:Hide()
  end
  for i = 1, GLINTS do
    local tex = f:CreateTexture(nil, "OVERLAY")
    local tint = f:CreateTexture(nil, "ARTWORK")
    if tex:SetTexture(GLINT_ART) == false then
      tex:SetColorTexture(1, 1, 1, 1)
      tint:Hide()
      tint = nil
    else
      tint:SetTexture(GLINT_ART)
      tint:SetBlendMode("BLEND")
      tint:SetVertexColor(1, 1, 1, 0)
      if tint.SetSnapToPixelGrid then tint:SetSnapToPixelGrid(false) end
    end
    tex:SetBlendMode("ADD")
    tex:SetVertexColor(1, 1, 1, 0)
    if tex.SetSnapToPixelGrid then tex:SetSnapToPixelGrid(false) end
    sparkle.glints[i] = { tex = tex, tint = tint }
  end
  f:SetScript("OnUpdate", animate)
  sparkle.frame = f
  return f
end

-- The plate's own health bar and name, hidden while the glints sit on it. Blizzard sets the
-- alpha again now and then: a hook keeps it at 0 until the glints move on.
local function keepHidden(frame)
  if veiled and veiled.frame == frame and not veiled.setting then
    veiled.setting = true
    pcall(frame.SetAlpha, frame, 0)
    veiled.setting = false
  end
end
local hooked = {}
local function veil(plate)
  local uf = type(plate) == "table" and plate.UnitFrame
  if type(uf) ~= "table" or not uf.SetAlpha then return end
  if uf.IsForbidden and ask(uf.IsForbidden, uf) ~= false then return end
  if veiled and veiled.frame == uf then return end
  local alpha = ask(uf.GetAlpha, uf)
  veiled = { frame = uf, alpha = type(alpha) == "number" and alpha or 1 }
  if not hooked[uf] and hooksecurefunc then
    hooked[uf] = true
    pcall(hooksecurefunc, uf, "SetAlpha", keepHidden)
  end
  keepHidden(uf)
end
local function unveil()
  if not veiled then return end
  local v = veiled
  veiled = nil
  pcall(v.frame.SetAlpha, v.frame, v.alpha)
end

local function release()
  unveil()
  if sparkle.frame and sparkle.plate then
    sparkle.frame:Hide()
    sparkle.frame:ClearAllPoints()
  end
  sparkle.plate, sparkle.kind = nil, nil
end

local function attach(plate, kind, grey, far)
  local f = makeSparkle()
  if sparkle.plate ~= plate or sparkle.kind ~= kind then
    release()
    f:ClearAllPoints()
    f:SetPoint("CENTER", plate, "CENTER", 0, OFFSET_Y)
    local now = GetTime()
    for _, g in ipairs(sparkle.glints) do respawn(g, now) end
    sparkle.since = now
    f:Show()
  end
  sparkle.plate, sparkle.kind, sparkle.grey, sparkle.far = plate, kind, grey, far
  veil(plate)
end

-- The soft target's nameplate: by its own token, else a shown plate whose unit is that object.
local function plateFor()
  local plate = ask(C_NamePlate.GetNamePlateForUnit, SOFT)
  if plate then return plate end
  for unit in pairs(plates) do
    if ask(UnitIsUnit, unit, SOFT) == true then
      plate = ask(C_NamePlate.GetNamePlateForUnit, unit)
      if plate then return plate end
    end
  end
end

-- Every 0.15 s while on.
local function evaluate()
  if not ready then return end
  if not wanted() then
    release()
    if applied or ns.db().nodeCVars then restore() end
    last.what = ns.db().noNodeSparkle and "off in settings" or conflict() and ("left to " .. conflict())
      or "this client has no soft target nameplates"
    return
  end
  if windowOpen() then return end
  if ask(InCombatLockdown) then release(); return end
  if not applied then apply() elseif not paused then recheck() end
  if paused then
    if paused == "unit" and movedOn() then resume() end
    release()
    last.what = "paused (" .. paused .. ")"
    return
  end
  if ask(UnitIsGameObject, SOFT) == true then
    local kind, grey = N.classify(SOFT)
    if kind and knows(kind) then
      setGate(true)
      local plate = plateFor()
      if plate then
        local far = ask(UnitIsInInteractRange, SOFT) == false
        attach(plate, kind, grey, far)
        last.what = kind .. (grey and " (skill too low)" or "") .. (far and ", out of reach" or "")
      else
        release()
        last.what = kind .. ", waiting for its nameplate"
      end
      return
    end
    setGate(false)
    release()
    last.what = kind and (kind .. ": not your profession") or "another object"
    return
  end
  setGate(false)
  release()
  if ask(UnitExists, SOFT) == true and ask(UnitIsDead, SOFT) == false and not ownInteractKey()
      and not isService(SOFT) then
    pause("unit")
    return
  end
  last.what = "nothing picked"
end
N.evaluate = evaluate

local poller = CreateFrame("Frame")
poller:Hide()
local since = 0
poller:SetScript("OnUpdate", function(_, elapsed)
  since = since + elapsed
  if since < POLL then return end
  since = 0
  local ok, err = pcall(evaluate)
  if not ok then last.error = tostring(err) end
end)

-- The Settings switch and the start.
function N.refresh()
  if not ready then return end
  if wanted() then
    apply()
    poller:Show()
  else
    poller:Hide()
    release()
    resume()
    restore()
  end
end

local function check()
  if ready and wanted() and not paused and not ask(InCombatLockdown) and not windowOpen() then
    if applied then lastRecheck = 0; recheck() else apply() end
  end
end

local function start()
  if ready then return end
  ready = true
  -- A pause left over from the last session (logout while paused).
  local db = ns.db()
  if db.nodePaused and not ask(InCombatLockdown) then
    paused = "old"
    resume()
  end
  N.refresh()
  for _, s in ipairs(N.CHECKS) do ns.after(s, check) end
end

local events = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT",
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_SOFT_INTERACT_CHANGED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE", "SPELLS_CHANGED" }) do
  pcall(events.RegisterEvent, events, ev) -- unknown events throw in Forever
end
events:SetScript("OnEvent", function(_, event, arg)
  if event == "PLAYER_ENTERING_WORLD" then
    for k in pairs(interacting) do interacting[k] = nil end -- a loading screen closes every NPC window
    if not ready then ns.after(2, start) else check() end
  elseif event == "PLAYER_REGEN_DISABLED" then
    -- Just before combat locks the settings: no plate, and soft targeting paused.
    release()
    if ready and wanted() then setGate(false); pause("combat") end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if pendingCombat == "apply" then apply() elseif pendingCombat == "restore" then restore() end
    pendingCombat = nil
    if paused == "combat" then resume() end
  elseif event == "PLAYER_LOGOUT" then
    -- The game saves its settings now: they keep yours, and the next login sets the Codex's again.
    if applied then resume(); restore() end
  elseif event == "NAME_PLATE_UNIT_ADDED" then
    if type(arg) == "string" and not secret(arg) then plates[arg] = true end
  elseif event == "NAME_PLATE_UNIT_REMOVED" then
    if type(arg) == "string" and not secret(arg) then
      plates[arg] = nil
      local plate = C_NamePlate and ask(C_NamePlate.GetNamePlateForUnit, arg)
      if plate and plate == sparkle.plate then release() end
    end
  elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then
    release() -- a plate handed on to the next target doesn't show the change itself
    if ready then pcall(evaluate) end
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    interacting[(arg ~= nil and not secret(arg)) and arg or "?"] = GetTime()
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    if arg ~= nil and not secret(arg) and interacting[arg] then
      interacting[arg] = nil
    else
      for k in pairs(interacting) do interacting[k] = nil end
    end
  end
end)

-- For /codex debug.
function ns.nodeSparkleDebugLines()
  local parts = {}
  for _, name in ipairs(ORDER) do
    parts[#parts + 1] = name:gsub("^SoftTarget", ""):gsub("^nameplateGameObjectMax", "Plate") .. "=" .. tostring(getCVar(name))
  end
  return {
    "node sparkle: " .. (last.what or "?") .. (paused and (", paused " .. paused) or "")
      .. (last.error and (", error " .. last.error) or ""),
    "node sparkle settings: " .. table.concat(parts, " ") .. (ownInteractKey() and ", own interact key" or ""),
    "node sparkle: settings set again " .. (last.reapplied or 0) .. " times"
      .. (last.putBack and (" (the game had put back " .. last.putBack .. ")") or "")
      .. (last.refused and (", refused: " .. last.refused) or ""),
  }
end
