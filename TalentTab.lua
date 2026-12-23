-- TalentTab.lua: the Talents tab. Path cards (the Codex guide, a path per spec, Custom), the full game
-- tree for all three trees side by side with your path's ranks at the level shown, the talent you
-- clicked with every point the path puts into it, and every point in order. Window.lua keeps the tab
-- and calls ns.renderTalents(V); drawing goes through ns.ui.

local _, ns = ...
local C, plain = ns.C, ns.plain

local CARD_H, TREE_GAP = 64, 8
local CELL_H, NODE = 52, 32
local CUSTOM_ICON = "inv_misc_note_01"

local selectedTalent
local editing = false   -- the custom path editor: clicks on the tree place points
local lastRefusal       -- why the editor refused the last click
local clearArmed        -- GetTime() of the first click on Clear (the second, within 5 s, clears)

local function accent(a) return { C.accent[1], C.accent[2], C.accent[3], a } end

-- The tree with your path's points: { tabs, talents = { { name, icon, max, tab, row, col, prereq, tip,
-- points = { { level, rank, text } } } }, byName }.
local function model(plan)
  local tree = ns.talentTree()
  if not tree then return nil end
  local talents, byName = {}, {}
  for _, t in ipairs(tree.talents) do
    local m = { name = t.name, icon = t.icon, max = t.max, tab = t.tab, row = t.row, col = t.col,
      prereq = t.prereq, tip = t.tip, points = {} }
    talents[#talents + 1], byName[t.name] = m, m
  end
  local ranks = {}
  for _, p in ipairs(plan) do
    local m = byName[p.name]
    if m then
      for l = p.from, p.to do
        ranks[p.name] = (ranks[p.name] or 0) + 1
        m.points[#m.points + 1] = { level = l, rank = ranks[p.name], text = (l == p.from or p.more == "") and p.why or p.more }
      end
    end
  end
  for _, m in ipairs(talents) do table.sort(m.points, function(a, b) return a.level < b.level end) end
  return { tabs = tree.tabs, talents = talents, byName = byName }
end

-- A talent's rank at level V, its next point after V, and whether V's point goes into it.
local function rankAt(t, V)
  local r, nextP, here = 0, nil, false
  for _, p in ipairs(t.points) do
    if p.level <= V then
      r = p.rank
      if p.level == V then here = true end
    elseif not nextP then
      nextP = p
    end
  end
  return r, nextP, here
end

local function outline(x, y, w, h, color)
  local rect = ns.ui.rect
  rect(x, y, w, 2, color, "border", 1); rect(x, y + h - 2, w, 2, color, "border", 1)
  rect(x, y, 2, h, color, "border", 1); rect(x + w - 2, y, 2, h, color, "border", 1)
end

local function splitText(plan)
  local s = ns.talentSplit(plan)
  return s[1] .. " / " .. s[2] .. " / " .. s[3]
end

local function pathPlan(p)
  if p.custom then
    local key = ns.talentPathKey()
    return key == "custom" and ns.talentPlan() or {}
  end
  return p.plan or {}
end

----------------------------------------------------------------------------
-- Path cards
----------------------------------------------------------------------------

local function drawCards(y)
  local U = ns.ui
  local cardWidth = (U.W - 8) / 2
  local key, how = ns.talentPathKey()
  local paths = ns.talentPaths()
  for i, p in ipairs(paths) do
    local x = ((i - 1) % 2) * (cardWidth + 8)
    local cy = y + math.floor((i - 1) / 2) * (CARD_H + 8)
    local chosen = p.key == key
    U.box(x, cy, cardWidth, CARD_H, C.panel, chosen and C.gold or C.edge)
    if chosen then U.rect(x + 3, cy + 3, cardWidth - 6, CARD_H - 6, accent(0.16)) end
    local plan = pathPlan(p)
    local first = plan[1]
    -- three lines: the spec, then its role and split, then its tags (long names never meet the tags)
    U.icon(p.custom and CUSTOM_ICON or (first and first.icon) or CUSTOM_ICON, x + 10, cy + 14, 34)
    U.T(p.spec, x + 54, cy + 7, cardWidth - 64, "head", chosen and C.titleInk or C.light)
    U.T(p.role ~= "" and p.role or " ", x + 54, cy + 29, 140, "small", C.dim)
    U.T(p.custom and (#ns.customPoints() .. " of 51 placed") or splitText(plan), x + 150, cy + 29, cardWidth - 160,
      "small", C.light, "RIGHT")
    local tag = p.guide and "Codex guide" or ""
    if chosen then tag = tag ~= "" and (tag .. "  -  Chosen") or "Chosen" end
    U.T(tag, x + 54, cy + 45, cardWidth - 64, "label", chosen and C.gold or C.goldDim)
    local tip = plain(p.note or "") .. (p.custom and "" or ("\n\nAt 60: " .. splitText(plan) .. " (" .. table.concat(ns.talentTree().tabs, " / ") .. ")"))
      .. (chosen and "\n\nYou follow this path." or "\n\nClick to follow this path. It's saved for this character.")
    U.hit(x, cy, cardWidth, CARD_H, p.spec .. (p.guide and " (Codex guide)" or ""), tip, function()
      ns.setTalentPath(p.key)
      selectedTalent, lastRefusal = nil, nil
      if p.key ~= "custom" then editing = false end
      U.refresh()
    end, "Path: " .. p.spec)
  end
  y = y + math.ceil(#paths / 2) * (CARD_H + 8) + 2
  local p = ns.talentPath()
  if p then
    if p.note and p.note ~= "" then y = y + U.T(plain(p.note), 0, y, U.W, "body", C.light) + 4 end
    if not p.guide then
      local _, from = ns.pathMacros()
      local text = "Macros and tips follow the " .. ns.D.spec .. " guide."
      if from and not from.guide then
        text = (from == p and "Macros follow this path" or ("Macros follow the " .. from.spec .. " path")) ..
          "; tips follow the " .. ns.D.spec .. " guide."
      end
      y = y + U.T(text, 0, y, U.W, "small", C.dim) + 4
    end
    if how == "matched" then
      y = y + U.T("Picked from the talents you have spent. Choose one to keep it.", 0, y, U.W, "small", C.gold) + 4
    end
  end
  return y + 8
end

----------------------------------------------------------------------------
-- The tree: three trees side by side, every talent at the game's row and column
----------------------------------------------------------------------------

local function nodeSpot(px, gy, cellWidth, t)
  return px + 8 + (t.col - 1) * cellWidth + math.floor((cellWidth - NODE) / 2), gy + (t.row - 1) * CELL_H
end

-- Prerequisite lines: from the prerequisite's bottom (or its side) to the talent's top.
local function drawLink(px, gy, cellWidth, from, to, lit)
  local rect = ns.ui.rect
  local fx, fy = nodeSpot(px, gy, cellWidth, from)
  local tx, ty = nodeSpot(px, gy, cellWidth, to)
  local color = lit and C.gold or { 0.52, 0.50, 0.44, 0.9 }
  local cx = tx + NODE / 2 - 1
  local draw = rect
  if ns.art.kit() then
    -- inlaid: a dark groove under the line
    draw = function(x, y, w, h, c, layer, sub)
      rect(x - 1, y - 1, w + 2, h + 2, { 0, 0, 0, 0.7 }, layer, sub - 1)
      return rect(x, y, w, h, c, layer, sub)
    end
  end
  if from.col == to.col then
    draw(cx, fy + NODE, 2, math.max(0, ty - fy - NODE), color, "border", 2)
  else
    -- out of the prerequisite's side, then down into the talent
    local midY = fy + NODE / 2 - 1
    if from.col < to.col then draw(fx + NODE, midY, math.max(0, cx + 2 - fx - NODE), 2, color, "border", 2)
    else draw(cx, midY, math.max(0, fx - cx), 2, color, "border", 2) end
    draw(cx, midY, 2, math.max(0, ty - midY), color, "border", 2)
  end
end

-- The little engraving at the head of each tree, by the tree's name (all from the one thumbnail file).
local TREE_PLATE = {
  { "arms", "duel" }, { "fury", "battle" }, { "protection", "armory" }, { "retribution", "captain" },
  { "beast", "packlord" }, { "marksman", "forest" }, { "survival", "camp" }, { "assassination", "fallen" }, { "combat", "duel" },
  { "subtlety", "gloom" }, { "discipline", "library" }, { "shadow", "lich" }, { "elemental", "firemount" },
  { "enhancement", "warcity" }, { "arcane", "portal" }, { "fire", "fire" }, { "frost", "snow" }, { "affliction", "blight" },
  { "demonology", "fiend" }, { "destruction", "firemount" }, { "balance", "moonwell" }, { "feral", "packlord" },
  { "holy", "chapel" }, { "restoration", "healer" },
}
local function treePlate(name)
  name = tostring(name):lower()
  if name:find("feral", 1, true) then return "packlord" end -- (Feral Combat is no swordsman)
  for _, p in ipairs(TREE_PLATE) do if name:find(p[1], 1, true) then return p[2] end end
  return "road"
end

local function drawTrees(m, V, y, sel, editing, onNode)
  local U = ns.ui
  local treeWidth = (U.W - 2 * TREE_GAP) / 3
  local cellWidth = (treeWidth - 16) / 4
  local top = y
  local rows = 7 -- Forever's trees mostly stop at 7, but Affliction runs to 9
  for _, t in ipairs(m.talents) do rows = math.max(rows, t.row) end
  local own = ns.art.kit() ~= nil
  local head = own and 52 or 34
  local height = head + rows * CELL_H + 4
  local placed = editing and ns.customPoints()
  local last = placed and placed[#placed] -- the editor marks where the last point went
  for tab = 1, 3 do
    local px = (tab - 1) * (treeWidth + TREE_GAP)
    U.box(px, top, treeWidth, height, C.panel, C.edge)
    local got = 0
    for _, t in ipairs(m.talents) do
      if t.tab == tab then got = got + rankAt(t, V) end
    end
    if own then
      local g = C.gold
      ns.art.book.plate(U, treePlate(m.tabs[tab]), px + 8, top + 8, 68, { g[1], g[2], g[3], got > 0 and 0.85 or 0.4 }, "border", 1)
      local room = treeWidth - 84 - 40
      local _, fs = U.T(m.tabs[tab], px + 84, top + 14, room, "head", got > 0 and C.gold or C.goldDim or C.gold)
      fs:SetWordWrap(false)
      U.T(tostring(got), px + treeWidth - 50, top + 14, 38, "head", got > 0 and C.light or C.dim, "RIGHT")
      local line = U.rect(px + 10, top + 45, treeWidth - 20, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
      ns.fade(line, "HORIZONTAL", g[1], g[2], g[3], 0.6, 0.05)
    else
      U.T(m.tabs[tab], px + 10, top + 10, treeWidth - 50, "label", C.gold)
      U.T(tostring(got), px + 10, top + 10, treeWidth - 20, "label", got > 0 and C.light or C.dim, "RIGHT")
    end
    local gy = top + head
    for _, t in ipairs(m.talents) do
      if t.tab == tab then
        for _, pn in ipairs(t.prereq or {}) do
          local from = m.byName[pn]
          if from and from.tab == tab then drawLink(px, gy, cellWidth, from, t, rankAt(from, V) >= from.max) end
        end
      end
    end
    for _, t in ipairs(m.talents) do
      if t.tab == tab then
        local nx, ny = nodeSpot(px, gy, cellWidth, t)
        local r, nextP, here = rankAt(t, V)
        if editing then here = t.name == last end
        if here then U.rect(nx - 5, ny - 5, NODE + 10, NODE + 10, accent(0.5), "border", 0) end
        if t == sel then outline(nx - 3, ny - 3, NODE + 6, NODE + 6, C.gold) end
        local f = U.icon(t.icon, nx, ny, NODE)
        local blocked
        if editing then blocked = select(2, ns.talentCanAdd(placed, t.name)) end
        local rankInk
        if r == 0 then
          f.tex:SetDesaturated(true); f.tex:SetVertexColor(0.65, 0.65, 0.65)
          f.ring:SetColorTexture(0.38, 0.38, 0.38, 0.9)
          rankInk = { 0.75, 0.75, 0.75, 1 }
        elseif r >= t.max then
          f.ring:SetColorTexture(ns.rgba(C.gold)); rankInk = C.gold
        else
          f.ring:SetColorTexture(0.3, 0.9, 0.35, 1); rankInk = { 0.4, 1, 0.45, 1 }
        end
        if editing and blocked then f.tex:SetVertexColor(0.45, 0.45, 0.45) end
        f:SetScript("OnClick", function() onNode(t) end)
        f.tipTitle = t.name .. "  " .. r .. "/" .. t.max
        local lead
        if editing then
          lead = blocked and (blocked .. ". ") or ("Click to put level " .. (10 + #placed) .. "'s point here. ")
        else
          lead = (here and ("Level " .. V .. ": your point goes here. ") or "") ..
            (nextP and ("Next point at level " .. nextP.level .. ". ") or (#t.points > 0 and "All points taken. " or "Not in this path. "))
        end
        f.tipText = lead .. plain(t.tip or "") .. (editing and "" or "\n\nClick for every point and why.")
        -- rank tag on the corner, like the talent window
        U.rect(nx + 12, ny + 20, 22, 13, { 0, 0, 0, 0.88 }, nil, 0, nil, true)
        U.T(r .. "/" .. t.max, nx + 12, ny + 20, 22, "small", rankInk, "CENTER", true)
        if editing then
          if here then U.T("Lv " .. (9 + #placed), nx - 5, ny + NODE + 2, NODE + 10, "label", C.gold, "CENTER") end
        else
          if here then
            U.T("NOW", nx - 5, ny + NODE + 2, NODE + 10, "label", C.gold, "CENTER")
          elseif nextP then
            U.T("Lv " .. nextP.level, nx - 5, ny + NODE + 2, NODE + 10, "small", C.dim, "CENTER")
          end
        end
      end
    end
  end
  return top + height + 12
end

----------------------------------------------------------------------------
-- The custom path editor
----------------------------------------------------------------------------

local SHARE_HELP = "The code is selected: press Ctrl+C (Cmd+C on a Mac) to copy it. On another character, " ..
  "open Talents > Custom > Paste code to follow the same path."
local PASTE_HELP = "Paste a Talent Codex code here with Ctrl+V (Cmd+V on a Mac), then click Use this code. " ..
  "It replaces your custom path."

local function buttonWidth(label) return math.max(64, #label * 7 + 22) end

local presetMessage, deletePreset, deleteUntil

local function drawPresets(U, y, count)
  U.T("SAVED PRESETS", 16, y + 4, 230, "label", C.gold)
  local save = U.btn("Save preset", U.W - 128, y, 112, count > 0 and function()
    ns.showMacroCopy({ copyTitle = "Name your talent preset", body = "", paste = true, singleLine = true, acceptLabel = "Save preset",
      help = "Save a copy of your current custom path under a name, such as Leveling or Tank.",
      onAccept = function(text)
        local ok, why = ns.saveTalentPreset(text)
        if ok then presetMessage = nil; U.refresh() end
        return ok, why
      end })
  end or nil, false, count == 0 and "Place at least one point before saving a preset." or nil)
  save.codexLabel = "Save preset"
  y = y + 30
  if #ns.talentPresets() == 0 then
    y = y + U.T("Save a custom path to switch between builds later.", 16, y, U.W - 32, "small", C.dim) + 6
  end
  for _, preset in ipairs(ns.talentPresets()) do
    local label = "Load preset: " .. preset.name
    local h = U.T(preset.name, 26, y + 5, U.W - 274, "body", C.light)
    U.T(#preset.points .. " of 51 points", 26, y + h + 6, U.W - 274, "small", C.dim)
    h = h + 23
    U.rect(16, y, U.W - 32, h, C.wash)
    U.rect(16, y + h - 1, U.W - 32, 1, C.edgeSoft, "border")
    U.btn("Load", U.W - 228, y + (h - 22) / 2, 82, function()
      local ok, why = ns.loadTalentPreset(preset)
      if ok then editing, clearArmed, lastRefusal = false, nil, nil end
      deletePreset, presetMessage = nil, why
      U.refresh()
    end, false, "Load " .. #preset.points .. " points into your custom path. This replaces the points in the editor.").codexLabel = label
    local confirm = deletePreset == preset and GetTime() < deleteUntil
    U.btn(confirm and "Confirm delete" or "Delete", U.W - 138, y + (h - 22) / 2, 112, function()
      if deletePreset == preset and GetTime() < deleteUntil then
        ns.deleteTalentPreset(preset)
        deletePreset = nil
      else
        deletePreset, deleteUntil = preset, GetTime() + 5
      end
      U.refresh()
    end, confirm).codexLabel = (confirm and "Confirm delete: " or "Delete preset: ") .. preset.name
    y = y + h + 4
  end
  if presetMessage then y = y + U.T(presetMessage, 16, y, U.W - 32, "small", C.gold) + 6 end
  return y
end

local function drawEditor(y)
  local U = ns.ui
  local n = #ns.customPoints()
  local top = y
  y = y + 12
  U.T("YOUR CUSTOM PATH", 16, y, 300, "label", C.gold)
  y = y + 18
  U.T(n >= 51 and "Points placed: 51 of 51" or ("Points placed: " .. n .. " of 51 - next point is level " .. (10 + n)),
    16, y, U.W - 32, "body", C.light)
  y = y + 20
  if lastRefusal then y = y + U.T("Can't place it: " .. lastRefusal, 16, y, U.W - 32, "small", C.gold) + 4 end
  local x = 16
  local function button(label, w, onClick, tip, codex)
    if x + w > U.W - 16 then x, y = 16, y + 28 end
    local b = U.btn(label, x, y, w, onClick, false, tip)
    b.codexLabel = codex or label
    x = x + w + 6
    return b
  end
  button(editing and "Done" or "Edit path", 84, function()
    editing, lastRefusal = not editing, nil
    U.refresh()
  end, editing and "Stop placing points." or "Place points by clicking the tree, in level order.")
  button("Undo", 60, function()
    ns.customUndo()
    lastRefusal = nil
    U.refresh()
  end, "Take the last point back.")
  local now = GetTime and GetTime() or 0
  local armed = clearArmed and now - clearArmed < 5
  button(armed and "Click again to clear" or "Clear", armed and 146 or 64, function()
    local t = GetTime and GetTime() or 0
    if clearArmed and t - clearArmed < 5 then
      ns.customClear()
      clearArmed = nil
    else
      clearArmed = t
    end
    lastRefusal = nil
    U.refresh()
  end, "Remove every point (click twice).", "Clear")
  button("Share code", 96, function()
    ns.showMacroCopy({ copyTitle = "Share your talent path", body = ns.talentCode() or "", help = SHARE_HELP })
  end, "A short code for this path, to paste back later or on another character.")
  button("Paste code", 96, function()
    ns.showMacroCopy({ copyTitle = "Paste a talent path", body = "", paste = true, help = PASTE_HELP,
      onAccept = function(text)
        local ok, why = ns.readTalentCode(text)
        if ok then
          editing, lastRefusal = false, nil
          U.refresh()
        end
        return ok, why
      end })
  end, "Follow a path from a Talent Codex code.")
  y = y + 28
  if n == 0 then
    U.T("Start from:", 16, y + 4, 90, "small", C.dim)
    x = 96
    local function start(label, codex, tip, fn)
      button(label, buttonWidth(label), function()
        local ok, why = fn()
        editing, lastRefusal = true, (not ok) and why or nil
        U.refresh()
      end, tip, codex)
    end
    for _, p in ipairs(ns.talentPaths()) do
      if not p.custom then
        start(p.spec, "Start from: " .. p.spec, "Copy the " .. p.spec .. " path's points, then change them.",
          function() return ns.customFrom(p.key) end)
      end
    end
    if ns.traitRanks and ns.traitRanks() then
      start("My current talents", "Start from: My current talents", "Copy the talents you have spent, then plan the rest.",
        ns.customFromLive)
    end
    start("Start empty", "Start empty", "Place every point yourself.", function() return true end)
    y = y + 28
  end
  y = drawPresets(U, y, n)
  y = y + 4
  U.box(0, top, U.W, y - top, C.panel, C.edge)
  return y + 12
end

----------------------------------------------------------------------------
-- The tab
----------------------------------------------------------------------------

function ns.renderTalents(V)
  local U = ns.ui
  local W, T = U.W, U.T
  local chosen = ns.talentPath()
  local y = ns.art.book.kit.header(U, W, "TALENT PATHS  -  SAVED FOR THIS CHARACTER", "Pick how you spend your points", nil, nil,
    chosen and chosen.spec and ns.plain(chosen.spec):upper() or nil, C.gold)
  if not ns.talentTree() then
    return y + T("No talent tree for your class yet.", 0, y, W, "body", C.dim) + 10
  end
  y = drawCards(y)
  -- unspent points the path can spend now: one click learns them (TalentGuide.lua's ns.talentLearn)
  local list = not ns.db().noTalentLearn and ns.talentLearnList and ns.talentLearnList()
  if list then
    U.box(0, y, W, 40, C.panel, C.gold)
    local names = {}
    for _, p in ipairs(list) do names[#names + 1] = p.name .. " " .. p.rank .. "/" .. p.max end
    T((#list == 1 and "1 point" or (#list .. " points")) .. " to spend on your path: " .. table.concat(names, ", "),
      12, y + 6, W - 200, "small", C.light)
    local lines = {}
    for _, r in ipairs(ns.talentLearnTip(list)) do lines[#lines + 1] = r[1] .. ": " .. r[2] end
    local b = U.btn(ns.talentLearnLabel(list), W - 180, y + 9, 168, function()
      ns.talentLearn()
      U.refresh()
    end, true, table.concat(lines, "\n") .. "\n\nSpends your unspent points on your path, in level order.")
    b.codexLabel = "Learn talents"
    y = y + 48
  end
  local path = ns.talentPath()
  local custom = path and path.custom
  if not custom then editing = false end
  if custom then y = drawEditor(y) end
  local plan = ns.talentPlan()
  local m = model(plan)
  local shownLevel = editing and 60 or V
  y = y + U.sectionTitle("Talent tree", y, editing and "click a talent to place your next point"
    or ("your path at level " .. V .. "  -  click a talent for every point"))
  local sel = selectedTalent and m.byName[selectedTalent]
  if not sel then
    local hit = ns.talentAt(math.max(10, V))
    sel = hit and m.byName[hit.name]
  end
  y = drawTrees(m, shownLevel, y, sel, editing, function(t)
    if editing then
      local ok, why = ns.customAdd(t.name)
      lastRefusal = (not ok) and why or nil
    else
      selectedTalent = t.name
    end
    U.refresh()
  end)

  -- the selected talent: the game's tooltip, every point the path puts into it, and why
  if sel and not editing then
    local top = y
    y = y + 14
    local r = rankAt(sel, V)
    U.icon(sel.icon, 16, y, 40, sel.name, nil)
    T(sel.name, 66, y, W - 90, "head", C.ink)
    T(m.tabs[sel.tab] .. "  -  " .. r .. "/" .. sel.max .. " at level " .. V, 66, y + 22, W - 90, "small", C.inkSoft)
    y = y + 50
    y = y + T(plain(sel.tip or ""), 16, y, W - 32, "small", C.inkSoft) + 10
    if #sel.points == 0 then
      y = y + T("This path doesn't take " .. sel.name .. ".", 16, y, W - 32, "body", C.ink) + 6
    end
    for _, p in ipairs(sel.points) do
      local now, past = p.level == V, p.level < V
      local h = T(plain(p.text), 110, y + 3, W - 130, "body", past and C.inkSoft or C.ink)
      local rowH = math.max(20, h + 6)
      if now then U.rect(10, y - 2, W - 20, rowH + 2, accent(0.22), nil, 4) end
      T("Level " .. p.level, 16, y + 4, 60, "label", past and C.inkSoft or C.ink)
      T(p.rank .. "/" .. sel.max, 76, y + 4, 30, "label", past and C.inkSoft or C.ink, "CENTER")
      y = y + rowH + 4
    end
    y = y + 8
    U.box(0, top, W, y - top, C.parch, C.edge)
    y = y + 14
  end

  -- every point in order (click one to see that level), on its own card
  local K = ns.art.book.kit
  local listTop = y
  y = y + 12
  K.label(U, "EVERY POINT, IN ORDER", 14, y, W - 200)
  T("click a level to open it", 0, y, W - 16, "small", C.dim, "RIGHT")
  y = y + 24
  local me = UnitLevel("player")
  local L, R = 8, W - 8
  for l = 10, 60 do
    local hit, rank, text = ns.talentAt(l)
    if hit or ns.talentUnplanned(l) then
      if l == V then U.rect(L, y, R - L, 28, accent(0.18), nil, 2)
      elseif l % 2 == 0 then U.rect(L, y, R - L, 28, { 1, 1, 1, 0.025 }) end
      if l == me then U.rect(L, y, 3, 28, C.edge, "border") end
      T(tostring(l), L + 8, y + 7, 30, "label", l <= me and C.goldDim or C.gold, "RIGHT")
      if hit then
        U.icon(hit.icon, L + 46, y + 2, 24, hit.name, plain(text))
        T(hit.name .. "  " .. rank .. "/" .. hit.max, L + 80, y + 7, 330, "body", l < me and C.dim or C.light)
        T(hit.tree, 0, y + 8, R - 10, "small", C.dim, "RIGHT")
        U.hit(L, y, R - L, 28, "Level " .. l .. ": " .. hit.name .. " " .. rank .. "/" .. hit.max, plain(text),
          function() U.openLevel(l) end)
      else
        T("Not planned yet", L + 80, y + 7, 330, "body", C.dim)
        U.hit(L, y, R - L, 28, "Level " .. l .. ": not planned yet", "Place this point in the tree above.",
          function() U.openLevel(l) end)
      end
      y = y + 30
    end
  end
  y = y + 8
  U.box(0, listTop, W, y - listTop, C.panel, C.edgeSoft or C.edge)
  return y + 8
end
