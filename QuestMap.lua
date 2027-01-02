-- QuestMap.lua: the step icons (Blizzard's own gossip and cursor art, by step type) that the arrow,
-- the minimap, the world map and the step window share.
local _, ns = ...
local Q = ns.quests

local M = {}
ns.questMap = M

local ICONS = {
  accept = "Interface\\GossipFrame\\AvailableQuestIcon",
  turnin = "Interface\\GossipFrame\\ActiveQuestIcon",
  kill = "Interface\\Cursor\\Attack",
  loot = "Interface\\Cursor\\LootAll",
  fly = "Interface\\GossipFrame\\TaxiGossipIcon",
  getfp = "Interface\\GossipFrame\\TaxiGossipIcon",
  sethearth = "Interface\\GossipFrame\\BinderGossipIcon",
  hearth = "Interface\\GossipFrame\\BinderGossipIcon",
  buy = "Interface\\GossipFrame\\VendorGossipIcon",
  train = "Interface\\GossipFrame\\TrainerGossipIcon",
  boss = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  dungeon = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  plan = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  elite = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull",
  spot ="Interface\\TaxiFrame\\UI-Taxi-Icon-Highlight",
}
M.ICONS = ICONS

-- A complete step kills when its objectives say so ("slain", "killed") or the quest has creatures to
-- target and no item objective; otherwise it loots.
local function kills(step)
  local entry = step.quest and Q.log(step.quest)
  local texts = {}
  for _, obj in ipairs(entry and entry.objectives or {}) do
    if type(obj.text) == "string" then texts[#texts + 1] = obj.text end
  end
  for _, text in ipairs(type(step.objectives) == "table" and step.objectives or {}) do
    if type(text) == "string" then texts[#texts + 1] = text end
  end
  for _, text in ipairs(texts) do
    local lower = text:lower()
    if lower:find("slain", 1, true) or lower:find("killed", 1, true) then return true end
  end
  for _, obj in ipairs(entry and entry.objectives or {}) do
    if obj.type == "item" then return false end
  end
  for _, obj in ipairs(entry and entry.objectives or {}) do
    if obj.type == "monster" and not ns.english then return true end
  end
  local mobs = step.mobs or (ns.questMobs and step.quest and ns.questMobs[step.quest])
  return type(mobs) == "table" and #mobs > 0
end

local function iconKey(step)
  if type(step) ~= "table" then return end
  if step.type == "complete" then return kills(step) and "kill" or "loot" end
  return ICONS[step.type] and step.type or "spot"
end

-- The icon file for a step, or nil (the caller draws a gold dot) when the client lacks the file.
function ns.questIcon(step)
  local key = iconKey(step)
  if key and ns.art.hasFile(ICONS[key]) then return ICONS[key] end
end

-- Sharper art where the client has it: its crosshair cursors, the cursor icons without the
-- pointer tip, which Blizzard draws at each of SIZES. The files above are 16 px (gossip) or 32 px
-- (cursors, skull), stretched to the icon's size. A skull or a spot has no crosshair drawing.
local CROSSHAIR = { accept = "quest", turnin = "questturnin", kill = "attack", loot = "lootall", fly = "taxi",
  getfp = "taxi", sethearth = "innkeeper", hearth = "innkeeper", buy = "buy", train = "trainer" }
local SIZES = { 32, 48, 64, 96, 128 }
local atlasKnown = {}
local function hasAtlas(name)
  if atlasKnown[name] == nil then atlasKnown[name] = ns.art.hasAtlas(name) end
  return atlasKnown[name]
end

-- How many screen pixels `size` UI units on `tex` take: the UI is 768 units high at scale 1.
local function pixels(tex, size)
  local scale = tonumber(Q.try(tex.GetEffectiveScale, tex)) or 1
  local _, height = Q.try(GetPhysicalScreenSize)
  return size * scale * ((tonumber(height) or 1080) / 768)
end

-- A step's icon on a texture of `size` units: the smallest crosshair drawing at least that many
-- pixels (the largest past 128), else the file. Returns false when the client has neither.
local function setIcon(tex, step, size)
  local key = iconKey(step)
  if not key then return false end
  local name = CROSSHAIR[key]
  if name and type(tex.SetAtlas) == "function" then
    local want, pick = pixels(tex, size), nil
    for _, s in ipairs(SIZES) do
      pick = "crosshair_" .. name .. "_" .. s
      if s >= want then break end
    end
    if hasAtlas(pick) then
      local ok, r = pcall(tex.SetAtlas, tex, pick, false)
      if ok and r ~= false then return true end
    end
  end
  local path = ICONS[key]
  if ns.art.hasFile(path) and tex:SetTexture(path) ~= false then
    tex:SetTexCoord(0, 1, 0, 1) -- an atlas set on this texture before leaves its coordinates
    return true
  end
  return false
end
M.setIcon = setIcon

-- What a step asks of you, for the step window's chip and title row colours: "accept",
-- "turnin", "kill", "collect", "travel", "dungeon" or "other".
local KIND_OF = { accept = "accept", turnin = "turnin", collect = "collect", buy = "collect",
  ["goto"] = "travel", fly = "travel", getfp = "travel", boat = "travel", hearth = "travel", sethearth = "travel",
  dungeon = "dungeon", boss = "dungeon", plan = "dungeon", elite = "kill" }
local KIND_STYLE = {
  accept = { "Accept", { 1, 0.82, 0 } }, turnin = { "Turn in", { 0.45, 0.85, 0.4 } },
  kill = { "Kill", { 0.95, 0.45, 0.4 } }, collect = { "Collect", { 0.95, 0.65, 0.25 } },
  travel = { "Travel", { 0.4, 0.7, 1 } }, dungeon = { "Dungeon", { 0.7, 0.55, 1 } },
}
local OTHER_WORD = { note = "Note", train = "Train", grind = "Grind", abandon = "Abandon", use = "Use", rep = "Reputation" }
-- A travel chip says the step's own verb, so a flight path or a boat keeps its meaning.
local TRAVEL_WORD = { fly = "Fly", getfp = "Flight path", boat = "Boat", hearth = "Hearth", sethearth = "Bind" }

function ns.questStepKind(step)
  if type(step) ~= "table" then return "other" end
  if step.type == "complete" then
    if type(step.elite) == "string" then return "kill" end -- an elite to beat, whatever it drops
    return kills(step) and "kill" or "collect"
  end
  return KIND_OF[step.type] or "other"
end

-- The chip's label and colour { r, g, b } for a kind; "other" kinds use the step type's word and
-- the theme's accent, a boss step says Boss.
function ns.questKindStyle(kind, step)
  local style = KIND_STYLE[kind]
  if style then
    local label = style[1]
    if kind == "dungeon" and step and step.type == "boss" then
      if step.optionalBoss == "rare" then return { label = "Rare", color = KIND_STYLE.collect[2] } end
      label = "Boss"
    end
    if kind == "kill" and step and (step.type == "elite" or type(step.elite) == "string") then label = "Elite" end
    if kind == "travel" and step and TRAVEL_WORD[step.type] then label = TRAVEL_WORD[step.type] end
    -- a Fly step says Fly only when the arrow's way is a flight
    if step and step.type == "fly" and Q and Q.flyWay then
      local way = Q.flyWay(step)
      label = way == "ride" and "Ride" or way == "travel" and "Travel" or label
    end
    return { label = label, color = style[2] }
  end
  local t = step and step.type
  local word = OTHER_WORD[t] or (type(t) == "string" and (t:sub(1, 1):upper() .. t:sub(2))) or "Step"
  local c = ns.C.accent
  return { label = word, color = { c[1], c[2], c[3] } }
end

-- Show a step's icon on a texture, or a gold dot of `dot` px when the client lacks the art.
local function paintIcon(tex, step, size, dot)
  if setIcon(tex, step, size) then
    tex:SetSize(size, size)
  else
    tex:SetColorTexture(1, 0.82, 0, 1)
    tex:SetSize(dot, dot)
  end
end
M.paintIcon = paintIcon

----------------------------------------------------------------------------
-- Minimap: where the arrow leads (the step, quest database's nearest spawn, a flight master on a trip,
-- your corpse) gets a pin, or an edge arrow on the rim while it's off the minimap; the next two
-- steps get small numbered pins (faded on the rim while they're off it). Gold dots run from you to
-- the pin and, for a step's way in, on through its tunnel points (a bend dot at each) to the step;
-- they fade toward the rim and stop once you're there, where the pin's ring pulses once. Hovering a pin names it; clicks go through to the
-- minimap. Positions are east/north yards from you times pixels per yard (half the minimap / its
-- view radius), turned with you when the minimap rotates. Nothing moves while you stand still: a
-- soft glow runs along the dots toward the step instead.
----------------------------------------------------------------------------

local OUTDOOR = { 466.67, 400, 333.33, 266.67, 200, 133.33 } -- view diameters in yards by zoom 0-5
local INDOOR = { 300, 240, 180, 120, 80, 50 }
local ARROW_TEXTURE = "Interface\\AddOns\\LevelingCodex\\media\\quest-arrow.tga"
local DOTS, BENDS = 48, 6 -- dot pool: you to the pin, then on through the way in; bend dots
local DOT_GAP, DOT_START, FADE = 10, 8, 20 -- px between dots, clear of you, fade-out before the rim
local LINE_ALPHA, DIM = 0.85, 0.6
local FLIGHT, SPOT = { type = "fly" }, { type = "spot" } -- icons for a trip's flight master, a road
local pins
local nexts, nextsKey = {}, "" -- the next steps with a spot ({ step, spot, n }), from the last refresh
local layoutKey, iconFor, pulsedKey, glowStep
-- the shown dots in route order: litDot[i] = the texture, litAlpha[i] = its alpha before the glow
-- (parallel lists, refilled in place: a table per dot was garbage at every relayout while walking)
local litDot, litAlpha, litN = {}, {}, 0
local since = 0

local function viewRadius()
  local CM = C_Minimap
  if type(CM) == "table" and type(CM.GetViewRadius) == "function" then
    local r = tonumber((Q.try(CM.GetViewRadius)))
    if r and r > 0 then return r end
  end
  if type(Minimap.GetZoom) ~= "function" then return end
  local zoom = tonumber((Q.try(Minimap.GetZoom, Minimap)))
  if not zoom then return end
  local indoors = Q.try(IsIndoors)
  local diameter = ((indoors == true or indoors == 1) and INDOOR or OUTDOOR)[math.floor(zoom) + 1]
  return diameter and diameter / 2
end

-- The player's facing when the minimap turns with them, else 0.
local function rotation()
  if Q.try(GetCVar, "rotateMinimap") ~= "1" then return 0 end
  local facing = Q.try(GetPlayerFacing)
  if type(issecretvalue) == "function" and issecretvalue(facing) then return 0 end
  return type(facing) == "number" and facing or 0
end

-- Screen offset (right, up) of something `pixels` away at `angle` clockwise from the top.
local function screenOffset(angle, pixels)
  return math.sin(angle) * pixels, math.cos(angle) * pixels
end

-- How far out a spot is: to the rim of a round minimap, or the edge of a square one.
local function reach(x, y, square)
  return square and math.max(math.abs(x), math.abs(y)) or math.sqrt(x * x + y * y)
end

-- Pulled back onto the minimap's rim (a round one) or edge (a square one) when it's outside.
local function clamp(x, y, half, square)
  local limit = half * 0.95
  local r = reach(x, y, square)
  if r > limit then return x * limit / r, y * limit / r, true end
  return x, y, false
end

local function tip(self)
  -- (built here, on hover: the pins keep only what describes them, no table or text per relayout)
  local info = self.describe and self.describe(self) or self.info
  if not (GameTooltip and info) then return end
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(info.title)
  if info.sub then GameTooltip:AddLine(info.sub, 1, 1, 1, true) end
  if info.yards then GameTooltip:AddLine(math.floor(info.yards + 0.5) .. " yd away", 0.8, 0.8, 0.8) end
  GameTooltip:Show()
end

-- A pin: an icon that names its step on hover and lets clicks through to the minimap (where the
-- client can't split the two, no tooltip: the pin must not eat the minimap's clicks).
local function pinFrame(size, level)
  local f = CreateFrame("Frame", nil, pins)
  f:SetSize(size, size)
  f:SetFrameLevel(pins:GetFrameLevel() + level)
  f.icon = f:CreateTexture(nil, "OVERLAY")
  f.icon:SetPoint("CENTER")
  if type(f.SetMouseClickEnabled) == "function" and type(f.SetMouseMotionEnabled) == "function" then
    f:SetMouseMotionEnabled(true)
    f:SetMouseClickEnabled(false)
    f:SetScript("OnEnter", tip)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  end
  f:Hide()
  return f
end

local function makePins()
  pins = CreateFrame("Frame", "LevelingCodexMinimapPins", Minimap)
  pins:SetAllPoints(Minimap)
  pins:SetFrameLevel((tonumber(Minimap:GetFrameLevel()) or 1) + 5)
  pins:Hide()
  local function pool(count, size, sub)
    local list = {}
    for i = 1, count do
      local d = pins:CreateTexture(nil, "ARTWORK", nil, sub)
      d:SetSize(size, size)
      d:SetColorTexture(1, 0.82, 0, 1)
      d:Hide()
      list[i] = d
    end
    return list
  end
  pins.dots, pins.bends = pool(DOTS, 3, 0), pool(BENDS, 5, 1)
  pins.next = {}
  for i = 1, 2 do
    local f = pinFrame(10, 1)
    f.label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.label:SetPoint("TOPLEFT", f, "BOTTOMRIGHT", -3, 4)
    f.label:SetText(tostring(i))
    pins.next[i] = f
  end
  local c = pinFrame(16, 3)
  pins.current = c
  -- arrival: the same gold ring as the arrow's, pulsing once
  c.ring = c:CreateTexture(nil, "BACKGROUND")
  c.ring:SetSize(32, 32)
  c.ring:SetPoint("CENTER")
  c.ring:Hide()
  if ns.art.hasFile(ICONS.spot) and type(c.ring.CreateAnimationGroup) == "function" then
    c.ring:SetTexture(ICONS.spot)
    Q.try(c.ring.SetBlendMode, c.ring, "ADD")
    c.ring:SetVertexColor(1, 0.82, 0.25)
    c.pulse = c.ring:CreateAnimationGroup()
    local grow = c.pulse:CreateAnimation("Scale")
    if type(grow.SetScaleFrom) == "function" then
      Q.try(grow.SetScaleFrom, grow, 0.6, 0.6)
      Q.try(grow.SetScaleTo, grow, 1.6, 1.6)
    else
      Q.try(grow.SetScale, grow, 1.6, 1.6)
    end
    grow:SetDuration(0.6)
    local fade = c.pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetDuration(0.6)
    -- ends faded out (no frame back at full alpha before OnFinished hides it); pulse() resets it
    Q.try(c.pulse.SetToFinalAlpha, c.pulse, true)
    c.pulse:SetScript("OnFinished", function() c.ring:Hide() end)
  end
  pins.edge = pinFrame(14, 3)
  pins.all = { pins.current, pins.edge, pins.next[1], pins.next[2] }
  pins.edge.icon:SetSize(14, 14)
  pins.edgeArt = ns.art.hasFile(ARROW_TEXTURE)
  if pins.edgeArt then pins.edge.icon:SetTexture(ARROW_TEXTURE) else pins.edge.icon:SetColorTexture(1, 0.82, 0, 1) end
end

local function hideAll()
  pins.current:Hide()
  pins.edge:Hide()
  for _, f in ipairs(pins.next) do f:Hide() end
  for _, d in ipairs(pins.dots) do d:Hide() end
  for _, d in ipairs(pins.bends) do d:Hide() end
  litN = 0
end

local function place(region, x, y)
  region:ClearAllPoints()
  region:SetPoint("CENTER", Minimap, "CENTER", x, y)
  region:Show()
end

-- Dots from (x1, y1) to (x2, y2), `skip1` / `skip2` px clear of the ends, from `pool` after its
-- first `used`; each fades out over the last FADE px before the rim. Returns how many are used and how
-- far into a next stretch the next dot would fall.
local function dotted(pool, used, x1, y1, x2, y2, skip1, skip2, alpha, limit, square)
  local dx, dy = x2 - x1, y2 - y1
  local len = math.sqrt(dx * dx + dy * dy)
  local r = skip1
  while r < len - skip2 and used < #pool do
    local x, y = x1 + dx * r / len, y1 + dy * r / len
    local f = math.min(1, (limit - reach(x, y, square)) / FADE)
    if f > 0.05 then
      used = used + 1
      place(pool[used], x, y)
      litN = litN + 1
      litDot[litN], litAlpha[litN] = pool[used], alpha * f
    end
    r = r + DOT_GAP
  end
  return used, math.max(0, r - len)
end

-- The glow: every fourth dot is bright, stepping toward the step six times a second. Only the
-- dots' alpha changes, so standing still moves nothing.
local function glow(force)
  local step = math.floor((tonumber(GetTime()) or 0) * 6)
  if step == glowStep and not force then return end
  glowStep = step
  for i = 1, litN do
    litDot[i]:SetAlpha(litAlpha[i] * ((i - step) % 4 == 0 and 1 or DIM))
  end
end

-- The icon for what the arrow leads to: the step's own, a flight master's on a flight trip.
local function goalIcon(goal)
  if goal.kind == "corpse" then return SPOT end
  if goal.kind == "leg" then
    local caption = type(goal.caption) == "string" and goal.caption or ""
    return (caption:find("^Fly") or caption:find("^Learn")) and FLIGHT or SPOT
  end
  return goal.step
end

local function goalInfo(goal, yards)
  local caption = type(goal.caption) == "string" and Q.plain(goal.caption):gsub("\n.*", "") or nil
  if goal.kind == "corpse" then return { title = "Your corpse", yards = yards } end
  local label = Q.plain(Q.label(goal.step))
  if goal.kind == "step" or not caption then return { title = label, yards = yards } end
  return { title = caption, sub = (goal.kind == "leg" and "For: " or "") .. label, yards = yards }
end

local function describeGoal(pin) return goalInfo(pin.goal, pin.yards) end
local function describeNext(pin)
  return { title = (pin.n == 1 and "Next: " or "Then: ") .. Q.plain(Q.label(pin.step)), yards = pin.yards }
end

-- Where a spot sits on the minimap from the layout's position (screenAt sets it): px, py, yards, bearing.
local sMap, sX, sY, sTurn, sPpy
local function screenAt(map, x, y, turn, ppy) sMap, sX, sY, sTurn, sPpy = map, x, y, turn, ppy end
local function screen(spot)
  if not (spot and spot.map and spot.x) then return end
  local bearing, yards = Q.vector(spot, sMap, sX, sY)
  if not bearing then bearing, yards = Q.worldVector(spot, sMap, sX, sY) end
  if not (bearing and yards) then return end
  local px, py = screenOffset(bearing + sTurn, yards * sPpy)
  return px, py, yards, bearing
end

local function pulse(key)
  if pulsedKey == key then return end
  pulsedKey = key
  local c = pins.current
  if c.pulse then
    c.pulse:Stop()
    c.ring:SetAlpha(1)
    c.ring:Show()
    c.pulse:Play()
  end
end

-- `chain`: the goal's spot, then the rest of a step's way in and the step (Q.pathRest).
-- `pinSpot`: the game's user waypoint the Codex set (ns.questMapPinSpot), or nil.
-- `lead`: the walking map's line to the goal's spot (Walk.lua W.follow), or nil.
local LEAD = 14 -- corners drawn ahead
-- Where that line leaves the minimap (from the last screenAt): the edge arrow sits there, so it points
-- the way you walk, not straight at the goal through a mountain. Nil when it stays inside.
local function exit(lead, gx, gy, limit, square)
  local line, ax, ay = lead.line, 0, 0
  for k = lead.i - 1, line.n do
    if k > lead.i and ns.walk.jumps(line, k - 1) then -- a portal inside the minimap: toward that
      local far = reach(ax, ay, square)
      if far < 1 then return end
      return ax * limit / far, ay * limit / far
    end
    local bx, by = gx, gy
    if k < line.n then bx, by = screen(k < lead.i and lead.aim or line.spots[k]) end
    if not bx then return end
    if reach(bx, by, square) > limit then
      local lo, hi = 0, 1
      for _ = 1, 10 do
        local mid = (lo + hi) / 2
        if reach(ax + (bx - ax) * mid, ay + (by - ay) * mid, square) > limit then hi = mid else lo = mid end
      end
      return ax + (bx - ax) * lo, ay + (by - ay) * lo
    end
    ax, ay = bx, by
  end
end
local function layout(map, x, y, half, radius, turn, square, goal, chain, pinSpot, lead)
  hideAll()
  local ppy, limit = half / radius, half * 0.95
  screenAt(map, x, y, turn, ppy)
  local lineOn = not ns.db().noMinimapLine
  local gx, gy, yards, bearing = screen(goal.spot)
  if not gx then return end
  local cx, cy, out = clamp(gx, gy, half, square)
  -- arrived only at the chain's last spot: near a tunnel point the arrow moves on by itself
  local here = #chain == 1 and goal.kind ~= "leg" and yards <= Q.arrived(goal.kind == "step" and "npc" or goal.kind)
  local icon = goalIcon(goal)
  if iconFor ~= icon then
    iconFor = icon
    paintIcon(pins.current.icon, icon, 16, 8)
  end
  -- off the minimap at the Codex's own map pin, the game's waypoint arrow already sits on the rim
  local s = goal.spot
  local gameArrow = out and goal.kind == "step" and pinSpot and pinSpot.map == s.map
    and math.abs(pinSpot.x - s.x / 100) <= 0.0001 and math.abs(pinSpot.y - s.y / 100) <= 0.0001
  local angle = bearing + turn
  if out and lead then
    local ex, ey = exit(lead, gx, gy, limit, square)
    if ex then cx, cy, angle, gameArrow = ex, ey, math.atan2(ex, ey), false end
  end
  local pin = out and pins.edge or pins.current
  pin.goal, pin.yards, pin.describe = goal, yards, describeGoal
  if not gameArrow then place(pin, cx, cy) end
  if out and pins.edgeArt then Q.try(pins.edge.icon.SetRotation, pins.edge.icon, -angle) end
  if here and not out then pulse(goal.key) elseif not here then pulsedKey = nil end
  if lineOn and not here then
    -- the walking map's line: corner by corner round what stands between, while it's in view
    local used, atX, atY, skip = 0, 0, 0, DOT_START
    if lead then
      local line = lead.line
      -- first to the spot the arrow points at, so both show the same way
      local tx, ty = screen(lead.aim)
      if tx and lead.aim ~= line.spots[lead.i] then
        used, skip = dotted(pins.dots, used, 0, 0, tx, ty, skip, 0, LINE_ALPHA, limit, square)
        atX, atY = tx, ty
      end
      for k = lead.i, math.min(line.n - 1, lead.i + LEAD) do
        if k > lead.i and ns.walk.jumps(line, k - 1) then atX = nil; break end -- nobody walks between a portal's ends
        local nx, ny = screen(line.spots[k])
        if not nx then break end
        used, skip = dotted(pins.dots, used, atX, atY, nx, ny, skip, 0, LINE_ALPHA, limit, square)
        local far = reach(nx, ny, square) > half * 1.6
        atX, atY = nx, ny
        if far then atX = nil; break end
      end
      if atX and (line.n - 1 > lead.i + LEAD or lead.i < line.n and ns.walk.jumps(line, line.n - 1)) then atX = nil end
    end
    if atX then used = dotted(pins.dots, used, atX, atY, lead and gx or cx, lead and gy or cy, skip, 8, LINE_ALPHA, limit, square) end
    -- on through the way in: a segment either end of which can't be placed draws nothing
    local fromX, fromY, bends = gx, gy, 0
    for i = 2, #chain do
      local nx, ny = screen(chain[i])
      if nx and fromX then
        used = dotted(pins.dots, used, fromX, fromY, nx, ny, i == 2 and 8 or 4, 4, LINE_ALPHA, limit, square)
      end
      if nx and reach(nx, ny, square) <= limit and bends < #pins.bends then
        bends = bends + 1
        place(pins.bends[bends], nx, ny)
      end
      fromX, fromY = nx, ny
    end
  end
  for _, t in ipairs(nexts) do
    local nx, ny, nyards = screen(t.spot)
    if not nx then break end -- another map: no pin and no line from here on
    local rx, ry, nout = clamp(nx, ny, half, square)
    local p = pins.next[t.n]
    p.step, p.n, p.yards, p.describe = t.step, t.n, nyards, describeNext
    place(p, rx, ry)
    p:SetAlpha(nout and 0.4 or 0.8)
  end
  glow(true)
  -- a tooltip open on a pin follows the new distance
  for _, p in ipairs(pins.all) do
    if GameTooltip and type(GameTooltip.IsOwned) == "function" and GameTooltip:IsOwned(p) then
      if p:IsShown() then tip(p) else GameTooltip:Hide() end
    end
  end
end

-- Where the line runs after you: the arrow's goal, then for a step's way in (`path`) the rest of
-- its points and the step itself (Q.pathRest). The minimap and the world map draw the same chain.
-- (`into`: a table to refill, the minimap's own, 20 times a second; the world map takes a new one)
local function goalChain(goal, into)
  local chain = into or {}
  for i = #chain, 1, -1 do chain[i] = nil end
  chain[1] = goal.spot
  if goal.kind == "step" and goal.spot.world and goal.step and goal.step.path then
    for _, p in ipairs(Q.pathRest(goal.step)) do chain[#chain + 1] = p end
  end
  return chain
end

local keyParts, miniChain = {}, {}
local putN = 0
local function put(v)
  if v == nil then v = false end
  putN = putN + 1
  if keyParts[putN] ~= v then keyParts[putN] = v; keyParts.changed = true end
end
local function update()
  local map, x, y = Q.position()
  local half = (tonumber(Minimap:GetWidth()) or 0) / 2
  local radius = viewRadius()
  local goal = ns.questArrowGoal and ns.questArrowGoal()
  local spot = goal and goal.spot
  if not (map and x and half > 0 and radius and spot) then
    if layoutKey ~= "" then layoutKey = ""; hideAll() end
    return
  end
  local turn, square = rotation(), Q.try(GetMinimapShape) == "SQUARE"
  -- a step's way in: from the tunnel point the arrow leads to, on through the rest to the step
  local chain = goalChain(goal, miniChain)
  local pinSpot = ns.questMapPinSpot and ns.questMapPinSpot()
  -- lay out again only when something that places the pins changed. Your own spot counts by where
  -- it puts the goal on the minimap, to the whole pixel (and the turn to a hundredth of a radian):
  -- walking moved every pin and dot twenty times a second before (2026-12-09, the hitch audit), now
  -- a couple of times a second, which still looks smooth on a 3 px dot.
  local bearing, yards = Q.vector(spot, map, x, y)
  if not bearing then bearing, yards = Q.worldVector(spot, map, x, y) end
  local gx, gy = 0, 0
  if bearing and yards then gx, gy = screenOffset(bearing + turn, yards * half / radius) end
  -- compared value by value with the last layout's (a joined string a frame was 450 bytes of
  -- garbage twenty times a second)
  local parts = keyParts
  putN = 0
  parts.changed = layoutKey ~= "laid"
  put(map); put(math.floor(gx + 0.5)); put(math.floor(gy + 0.5)); put(math.floor((yards or 0) + 0.5))
  put(math.floor(turn * 100 + 0.5)); put(half); put(radius); put(square)
  put(goal.kind); put(goal.key); put(goal.caption); put(nextsKey)
  put(ns.db().noMinimapLine and true or false)
  put(pinSpot and pinSpot.map or false); put(pinSpot and pinSpot.x or false); put(pinSpot and pinSpot.y or false)
  put(spot.map or false); put(spot.x or false); put(spot.y or false)
  for i = 2, #chain do put(chain[i].map or false); put(chain[i].x or false); put(chain[i].y or false) end
  local lead = goal.lead
  put(lead and lead.line or false); put(lead and lead.i or false)
  local n = putN
  if #parts ~= n then for i = #parts, n + 1, -1 do parts[i] = nil end; parts.changed = true end
  if parts.changed then
    layoutKey = "laid"
    layout(map, x, y, half, radius, turn, square, goal, chain, pinSpot, lead)
  else
    glow()
  end
end

----------------------------------------------------------------------------
-- World map: the same pins (current 20 px, next ones 14 px with a number) on the map canvas, for
-- the steps on the map it shows; hovering one shows the step. Redrawn when the map opens, changes
-- map, and on every refresh while it's open. The game's own waypoint still marks the current step.
----------------------------------------------------------------------------

local wpins, hooked

local function worldPin(size)
  local b = CreateFrame("Button", nil, wpins)
  b:SetSize(size, size)
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetPoint("CENTER")
  b:SetScript("OnEnter", function(self)
    if not (GameTooltip and self.step) then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(Q.plain(Q.label(self.step)))
    if type(self.step.text) == "string" then GameTooltip:AddLine(Q.plain(self.step.text), 1, 1, 1, true) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  b:Hide()
  return b
end

local function canvas()
  local frame = WorldMapFrame
  local scroll = type(frame) == "table" and frame.ScrollContainer
  return frame, type(scroll) == "table" and scroll.Child or nil, type(scroll) == "table" and scroll or nil
end

-- The route line on the world map: gold dots from you through the chain, in a holder drawn at
-- 1 / zoom like the pins (its units are canvas pixels times the zoom), WORLD_GAP apart or spread
-- out so a long line fits the pool. Returns how many dots it used.
local WORLD_DOTS, WORLD_GAP, WORLD_CLEAR = 160, 14, 9
local function worldDots(points, w, h, z)
  local holder = wpins.line
  holder:SetScale(1 / z)
  holder:SetSize(math.max(1, w * z), math.max(1, h * z))
  local pts, total = {}, 0
  local function seen(x, y) return x >= 0 and y >= 0 and x <= w * z and y <= h * z end
  for i, p in ipairs(points) do
    pts[i] = { p[1] / 100 * w * z, p[2] / 100 * h * z }
    if i > 1 and not p.jump then
      local dx, dy = pts[i][1] - pts[i - 1][1], pts[i][2] - pts[i - 1][2]
      total = total + math.sqrt(dx * dx + dy * dy)
    end
  end
  local gap = math.max(WORLD_GAP, total / WORLD_DOTS)
  local used, r = 0, WORLD_CLEAR
  for s = 2, #pts do
    local x1, y1, x2, y2 = pts[s - 1][1], pts[s - 1][2], pts[s][1], pts[s][2]
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    local stop = s == #pts and len - WORLD_CLEAR or len
    if points[s].jump then len, r, stop = 0, 0, -1 end -- through a portal: on from its other end
    while r <= stop and used < WORLD_DOTS and len > 0 do
      local px, py = x1 + dx * r / len, -(y1 + dy * r / len)
      if seen(px, -py) then
        used = used + 1
        local d = wpins.dots[used]
        d:ClearAllPoints()
        d:SetPoint("CENTER", holder, "TOPLEFT", px, py)
        d.edge:ClearAllPoints()
        d.edge:SetPoint("CENTER", holder, "TOPLEFT", px, py)
        d:Show()
        d.edge:Show()
      end
      r = r + gap
    end
    r = math.max(0, r - len)
  end
  return used
end

-- What the line depends on besides the map: your spot (tenths of a percent) and the arrow's goal.
local function lineKey()
  local map, x, y = Q.position()
  local goal = ns.questArrowGoal and ns.questArrowGoal()
  return tostring(map) .. ":" .. (x and math.floor(x * 10) or "-") .. ":" .. (y and math.floor(y * 10) or "-")
    .. ":" .. tostring(goal and goal.lead and goal.lead.line) .. ":" .. tostring(goal and goal.key) .. ":" .. tostring(goal and goal.spot and goal.spot.x)
end

-- The map's own pin level (the level quest tracker's pins get from the map), so our layer draws above
-- the map's art, which sits above the canvas's own level; without that manager, a little above it.
local function layerLevel(child)
  local frame = WorldMapFrame
  local mgr = type(frame.GetPinFrameLevelsManager) == "function" and Q.try(frame.GetPinFrameLevelsManager, frame)
  local level = type(mgr) == "table" and type(mgr.GetValidFrameLevel) == "function"
    and tonumber((Q.try(mgr.GetValidFrameLevel, mgr, "PIN_FRAME_LEVEL_AREA_POI"))) or nil
  return level or ((tonumber(child:GetFrameLevel()) or 1) + 20)
end

-- How much larger the map's zoom draws the canvas (1 = zoomed out).
local function zoom()
  local _, _, scroll = canvas()
  local s = scroll and tonumber((Q.try(scroll.GetCanvasScale, scroll)))
  return s and s > 0 and s or 1
end

function M.drawWorld()
  local frame, child = canvas()
  if not child then return end
  if not wpins then
    wpins = CreateFrame("Frame", "LevelingCodexWorldMapPins", child)
    wpins:SetAllPoints(child)
    wpins:SetFrameLevel((tonumber(child:GetFrameLevel()) or 1) + 20)
    -- zooming scales the canvas: pins are drawn again at 1 / zoom so they keep their size; the
    -- route line follows you (checked five times a second) and the arrow's goal
    wpins:SetScript("OnUpdate", function(_, elapsed)
      if zoom() ~= wpins.zoom then return M.drawWorld() end
      wpins.since = (wpins.since or 0) + (tonumber(elapsed) or 0)
      if wpins.since < 0.2 then return end
      wpins.since = 0
      if not ns.db().noWorldMapLine and lineKey() ~= wpins.where then M.drawWorld() end
    end)
    wpins.line = CreateFrame("Frame", nil, wpins)
    wpins.line:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
    -- each dot is a bright centre on a dark ring: plain gold vanishes on the parchment map
    wpins.dots = {}
    local disc = ns.art.hasFile(ns.art.FILES.circle) and ns.art.FILES.circle
    local function paint(t, size, r, g, b, a)
      t:SetSize(size, size)
      if disc then t:SetTexture(disc); t:SetVertexColor(r, g, b, a) else t:SetColorTexture(r, g, b, a) end
      t:Hide()
    end
    for n = 1, WORLD_DOTS do
      local d = wpins.line:CreateTexture(nil, "OVERLAY")
      paint(d, 5, 1, 0.92, 0.45, 1)
      d.edge = wpins.line:CreateTexture(nil, "ARTWORK")
      paint(d.edge, 9, 0.12, 0.05, 0, 0.9)
      wpins.dots[n] = d
    end
    wpins.current = worldPin(20)
    wpins.next = { worldPin(14), worldPin(14) }
    for n, pin in ipairs(wpins.next) do
      pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      pin.label:SetPoint("TOPLEFT", pin, "BOTTOMRIGHT", -4, 4)
      pin.label:SetText(tostring(n))
    end
  end
  wpins.current:Hide()
  for _, pin in ipairs(wpins.next) do pin:Hide() end
  local viewer = _G.LevelingCodexQuestViewer
  local row, i = Q.current()
  if ns.db().noWorldMapSteps or not row or not frame:IsShown() or not (viewer and viewer:IsShown()) then
    M.worldLine = ns.db().noWorldMapSteps and "none, Show steps on the world map is off"
      or not row and "none, no current step" or not frame:IsShown() and "none, the map is closed"
      or "none, the step window is hidden"
    wpins:Hide()
    return
  end
  local shown = Q.try(frame.GetMapID, frame)
  local level = layerLevel(child)
  if wpins.level ~= level then
    wpins.level = level
    wpins:SetFrameLevel(level)
    wpins.line:SetFrameLevel(level + 1)
    for _, pin in ipairs(wpins.next) do pin:SetFrameLevel(level + 2) end
    wpins.current:SetFrameLevel(level + 3)
  end
  local w, h = tonumber(child:GetWidth()) or 0, tonumber(child:GetHeight()) or 0
  local z = zoom()
  wpins.zoom = z
  local function put(pin, step, size, dot)
    local spot = Q.waypoint(step)
    if not (spot and spot.map == shown and spot.x and spot.y) then return end
    pin.step = step
    paintIcon(pin.icon, step, size, dot)
    -- a pin at 1 / zoom: its offsets are in its own units, so the canvas spot times the zoom
    pin:SetScale(1 / z)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", child, "TOPLEFT", spot.x / 100 * w * z, -spot.y / 100 * h * z)
    pin:Show()
  end
  put(wpins.current, row.step, 20, 10)
  for n, nextRow in ipairs(Q.upcoming(i, 2)) do put(wpins.next[n], nextRow.step, 14, 7) end
  -- the route line, on the map you're on: from you through the chain while it stays on this map
  local used = 0
  local map, px, py = Q.position()
  local goal = ns.questArrowGoal and ns.questArrowGoal()
  wpins.where = lineKey()
  local TO = { step = "the step", spawn = "the nearest spawn", leg = "the next leg of the trip", corpse = "your corpse" }
  if ns.db().noWorldMapLine then
    M.worldLine = "off (Settings > Route line on the world map)"
  elseif not (goal and goal.spot) then
    M.worldLine = "none, the arrow has no goal"
  elseif map ~= shown and not goal.lead then
    M.worldLine = "none, the map shows " .. tostring(shown) .. " and you're on " .. tostring(map)
  elseif not (px and py) then
    M.worldLine = "none, the game gives no position for you"
  else
    local points = map == shown and { { px, py } } or {}
    local lead, sw = goal.lead, ns.questWorld and ns.questWorld[shown]
    local over -- the line's last piece is a portal
    if lead and sw and sw[1] == lead.line.world then
      -- the walking map's line, on any map of this continent that shows a part of it
      local line = lead.line
      if map ~= shown then
        local sx, sy = Q.onMap(shown, map, px, py)
        if sx then points[1] = { sx, sy } end
      end
      for k = lead.i, line.n - 1 do
        points[#points + 1] = { (sw[3] - line.west[k]) / sw[5] * 100, (sw[2] - line.north[k]) / sw[4] * 100,
          jump = k > lead.i and ns.walk.jumps(line, k - 1) }
      end
      local gx, gy = Q.onMap(shown, goal.spot.map, goal.spot.x, goal.spot.y)
      over = lead.i < line.n and ns.walk.jumps(line, line.n - 1)
      if gx and map ~= shown then points[#points + 1] = { gx, gy, jump = over }; over = nil end
    end
    for n, spot in ipairs(goalChain(goal)) do
      if not (spot.map == shown and spot.x and spot.y) then break end
      points[#points + 1] = { spot.x, spot.y, jump = n == 1 and over }
    end
    if #points > 1 then used = worldDots(points, w, h, z) end
    M.worldLine = used .. " dots from you to " .. (TO[goal.kind] or "the step")
      .. (#points > 1 and "" or " (its spot is on map " .. tostring(goal.spot.map) .. ")")
      .. ", zoom " .. string.format("%.2f", z) .. ", canvas " .. math.floor(w) .. "x" .. math.floor(h)
      .. ", level " .. level
  end
  for n = used + 1, #wpins.dots do wpins.dots[n]:Hide(); wpins.dots[n].edge:Hide() end
  wpins:Show()
end

local function hookWorldMap()
  local frame = canvas()
  if hooked or type(frame) ~= "table" then return end
  hooked = true
  if type(frame.HookScript) == "function" then pcall(frame.HookScript, frame, "OnShow", function() M.drawWorld() end) end
  if type(frame.OnMapChanged) == "function" and type(hooksecurefunc) == "function" then
    pcall(hooksecurefunc, frame, "OnMapChanged", function() M.drawWorld() end)
  end
end

-- /codex debug: what the world map's route line did at its last draw.
function ns.questMapDebugLines()
  return { "world map line: " .. (M.worldLine or "not drawn yet (open the world map, then ask again)") }
end

-- Rebuild the pins for the current step (QuestGuide's refresh calls this).
function M.refresh()
  hookWorldMap()
  local frame = canvas()
  if type(frame) == "table" and frame:IsShown() then M.drawWorld() end
  if not Minimap then return end
  if not pins then
    makePins()
    pins:SetScript("OnUpdate", function(_, elapsed)
      since = since + (elapsed or 0)
      if since >= 0.05 then since = 0; update() end
    end)
  end
  local row, i = Q.current()
  local viewer = _G.LevelingCodexQuestViewer
  nexts, nextsKey = {}, ""
  if not row or ns.db().noMinimapSteps or not (viewer and viewer:IsShown()) or not Q.position() then
    pins:Hide()
    return
  end
  local parts = {}
  for n, nextRow in ipairs(Q.upcoming(i, 2)) do
    local spot = Q.waypoint(nextRow.step)
    if spot and spot.map and spot.x then
      nexts[#nexts + 1] = { step = nextRow.step, spot = spot, n = n }
      paintIcon(pins.next[n].icon, nextRow.step, 10, 6)
      parts[#parts + 1] = tostring(nextRow.key) .. "@" .. spot.map .. "," .. spot.x .. "," .. tostring(spot.y)
    end
  end
  nextsKey = table.concat(parts, ";")
  pins:Show()
  update()
end
