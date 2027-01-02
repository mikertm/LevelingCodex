-- QuestTab.lua: a journey board with an area path and one selected quest panel.
-- The rail opens paged route and dungeon tiles, focused quest-log categories,
-- party panels and option groups. The full itinerary is never drawn on Journey.
local _, ns = ...
local Q, U, C = ns.quests, ns.ui, ns.C
local W = U.W
local sub, allSteps = "route", false -- this session's page and area-card finished-step filter
local librarySection, query, draft = nil, "", ""
local guideView = "level"
local board = { expanded = false, stepPage = 1, routePage = 1, dungeonPage = 1 }

local STATUS = { pending = "To do", done = "Done", deferred = "Earlier", skipped = "Skipped", blocked = "Blocked" }
local GUIDE_TAG = { current = "Current", done = "Done", outleveled = "Outleveled", suggested = "Suggested", later = "Later" }
-- Leveling guides are listed by the band their first level falls in.
local BANDS = { { 1, 11, "LEVELS 1-12: STARTING ZONES" }, { 12, 19, "LEVELS 12-20" }, { 20, 29, "LEVELS 20-30" },
  { 30, 39, "LEVELS 30-40" }, { 40, 49, "LEVELS 40-50" }, { 50, 60, "LEVELS 50-60" } }

-- Text accompanies every colour: plans, previews and the guide being followed are different states.
-- The page kit (Art.lua, shared with the Professions tab) draws badges, tags, seals, bars and headers.
local Book = ns.art.book
local K = Book.kit
local function badge(text, x, y, w, color, paper) return K.badge(U, text, x, y, w, color, paper) end
local function pill(text, x, y, w, color, h) return K.pill(U, text, x, y, w, color, h) end

local function guideStyle(section)
  if section.raid then return "Raid", "Interface\\Icons\\INV_Misc_Head_Dragon_Black", { 1, 0.62, 0.42 } end
  if section.category == "dungeon" then return "Dungeon", "Interface\\Icons\\INV_Misc_Head_Dragon_01", { 0.75, 0.65, 1 } end
  if section.rep then return "Reputation", "Interface\\Icons\\INV_Scroll_05", C.gold end
  if section.holiday then return "Holiday", "Interface\\Icons\\" .. (Q.HOLIDAY_ICONS[section.holiday] or "INV_Misc_Gift_01"), C.gold end
  if section.category == "special" then return "Special chain", "Interface\\Icons\\INV_Misc_Key_14", C.gold end
  if section.class or section.side then return "Class quest", "Interface\\Icons\\INV_Misc_Book_11", C.green end
  return section.alternate and "Alternate route" or "Leveling route", "Interface\\Icons\\INV_Misc_Map_01", C.accent
end

-- The engraving a guide opens on: a hall for a dungeon or raid, else the land it is in.
local HALLS = {
  ["raid-onyxias-lair"] = "lair", ["raid-barrow-deeps"] = "barrow", ["raid-hyjal-summit"] = "worldtree",
  ["alcaz-prison"] = "cells", ["blackfathom-deeps"] = "drowned", ["blackmaw-hold"] = "packlord",
  ["blackrock-depths"] = "greatforge", ["city-of-dalaran"] = "sorcerer", deadmines = "bay",
  ["dire-maul-east"] = "forest", ["dire-maul-north"] = "colossus", ["dire-maul-west"] = "library",
  ["drowned-city"] = "drowned", ["excavation-site"] = "lode", gnomeregan = "forge", ["hall-of-thanes"] = "doors",
  ["krol-dok-stronghold"] = "bridge", ["lower-blackrock-spire"] = "firemount", ["upper-blackrock-spire"] = "wyrm",
  maraudon = "chasm", ["ragefire-chasm"] = "fire", ["razorfen-downs"] = "lich", ["razorfen-kraul"] = "thorns",
  ["ruins-of-lordaeron"] = "ruins", ["scarlet-monastery-armory"] = "armory", ["scarlet-monastery-cathedral"] = "chapel",
  ["scarlet-monastery-graveyard"] = "crypt", ["scarlet-monastery-library"] = "library", scholomance = "crypt",
  ["shadowfang-keep"] = "oldtower", ["shapers-terrace"] = "portal", stockade = "cells", stratholme = "blight",
  ["sunken-temple"] = "drowned", uldaman = "doors", ["wailing-caverns"] = "thorns", ["zul-farrak"] = "ziggurat",
  -- the factions and the feasts
  ["rep-timbermaw"] = "forest", ["rep-cenarion-circle"] = "moonwell", ["rep-thorium"] = "greatforge",
  ["rep-steamwheedle"] = "harbor", ["rep-bloodsail"] = "ship", ["rep-ravenholdt"] = "oldtower",
  ["rep-argent-dawn"] = "chapel", ["rep-gelkis"] = "marchers", ["rep-magram"] = "battle", ["rep-wintersaber"] = "snow",
  ["rep-stormwind"] = "heroes", ["rep-ironforge"] = "doors", ["rep-gnomeregan"] = "forge", ["rep-darnassus"] = "worldtree",
  ["rep-orgrimmar"] = "warcity", ["rep-thunder-bluff"] = "bluffs", ["rep-undercity"] = "crypt", ["rep-darkspear"] = "coast",
  lunar = "moonwell", love = "market", children = "ride", midsummer = "fire", harvest = "plains", hallow = "gloom",
  winter = "hearthlight", darkmoon = "crossroads",
  -- the special chains
  ["seeking-caitlin"] = "lode", ["cozy-sleeping-bag"] = "camp", ["onyxia-attunement"] = "lair", ["ubrs-seal"] = "wyrm",
  ["molten-core-attunement"] = "firemount", ["scholomance-key"] = "crypt", ["shadowforge-key"] = "greatforge",
  ["argent-dawn-commission"] = "chapel", ["the-orphan"] = "oldtower",
  ["first-mount-human"] = "ride", ["first-mount-dwarf"] = "ride", ["first-mount-gnome"] = "ride", ["first-mount-nightelf"] = "ride",
  ["first-mount-skyborne"] = "ride", ["first-mount-orc"] = "ride", ["first-mount-troll"] = "ride", ["first-mount-tauren"] = "ride", ["first-mount-scourge"] = "ride", mirrorscale = "lair",
  ["armory-of-sunnyglade"] = "crypt", ["ruzzgots-shipment"] = "market",
  ["highway-robbery"] = "road",
}
local areaName, guidePlate
-- A list row's small engraving (the scroll or the feast's icon without the art); rowWords is where
-- the words start beside it.
local function rowPlate(section, y, h, file)
  local g = C.gold
  if ns.art.kit() and Book.plate(U, guidePlate(section), 8, y + math.floor((h - 34) / 2), 68, { g[1], g[2], g[3], 0.8 }, "border", 0) then return end
  K.glyph(U, file, 9, y + 10, 20)
end
local function rowWords() return ns.art.kit() and 88 or 40 end

function guidePlate(section)
  local id = (section.id or ""):gsub("^dungeon%-", ""):gsub("%-horde$", "")
  local hall = HALLS[id] or section.holiday and HALLS[section.holiday]
  if hall then return hall end
  if section.category == "dungeon" then return "descent" end
  if section.holiday then return "hearthlight" end
  if section.rep then return "gavel" end
  if section.class or section.side and not section.category then return "maptable" end
  local lands = ns.journey and ns.journey.landPlate
  return lands and lands(areaName(section.zone, section)) or "road"
end

function areaName(map, section)
  local info = map and Q.try(C_Map and C_Map.GetMapInfo, map)
  if type(info) == "table" and info.name then return Q.plain(info.name) end
  local _, sections = Q.rows()
  for _, candidate in ipairs(sections) do
    if map and candidate.zone == map and not candidate.category and not candidate.side and not candidate.manual then
      return Q.plain(candidate.title)
    end
  end
  return Q.plain(section.title)
end

-- Decorative art is a texture: a row has one hit target and one controller focus stop.
local function glyph(file, x, y, size) K.glyph(U, file, x, y, size) end
local function seal(file, x, y, size) K.seal(U, file, x, y, size) end

-- An empty list says so in a dark card: an icon, a short heading and what would fill it.
local EMPTY_ICON = "Interface\\Icons\\INV_Misc_Note_01"
local function emptyState(y, title, text, file)
  glyph(file or EMPTY_ICON, 14, y + 14, 28)
  local th = U.T(title, 54, y + 14, W - 68, "body", C.light)
  local dh = text and U.T(text, 54, y + 18 + th, W - 68, "small", C.dim) or 0
  local h = math.max(56, th + dh + 34)
  U.box(0, y, W, h, C.panel, C.edgeSoft)
  return h + 8
end

-- A thin progress bar on the dark track: green once full.
local function progressBar(x, y, w, done, total, color) K.bar(U, x, y, w, done, total, color) end

-- Use the client's map layer, assembled in the same row-major order as its
-- world map. Clip each tile's coordinates instead of opening/changing that map.
-- Dedicated pools keep these images clear of gradients left on colour textures.
local function mapPreview(map, x, y, w, h)
  if not map then return false end
  local layers = Q.try(C_Map and C_Map.GetMapArtLayers, map)
  local files = Q.try(C_Map and C_Map.GetMapArtLayerTextures, map, 1)
  local layer = type(layers) == "table" and layers[1]
  if type(layer) ~= "table" or type(files) ~= "table" then return false end
  local lw, lh = tonumber(layer.layerWidth), tonumber(layer.layerHeight)
  local tw, th = tonumber(layer.tileWidth), tonumber(layer.tileHeight)
  if not (lw and lh and tw and th) or lw <= 0 or lh <= 0 or tw <= 0 or th <= 0 then return false end
  local cols, rows = math.ceil(lw / tw), math.ceil(lh / th)
  if cols * rows > 64 then return false end
  for i = 1, cols * rows do
    if not files[i] or not ns.art.hasFile(files[i]) then return false end
  end
  local scale = math.max(w / lw, h / lh)
  local left, top = (lw - w / scale) / 2, (lh - h / scale) / 2
  local right, bottom = left + w / scale, top + h / scale
  local function tile(file, tx, ty, pw, ph, fw, fh, sublevel)
    local l, t = math.max(tx, left), math.max(ty, top)
    local r, b = math.min(tx + pw, right, lw), math.min(ty + ph, bottom, lh)
    if r <= l or b <= t or not file or not ns.art.hasFile(file) then return end
    local texture = U.rect(x + (l - left) * scale, y + (t - top) * scale,
      (r - l) * scale, (b - t) * scale, C.panel, "border", sublevel, "questMapTile")
    if texture:SetTexture(file) == false then texture:Hide()
    else
      texture:SetTexCoord((l - tx) / fw, (r - tx) / fw, (t - ty) / fh, (b - ty) / fh)
      texture:SetVertexColor(1, 1, 1, 1)
    end
  end
  for row = 0, rows - 1 do
    for col = 0, cols - 1 do
      tile(files[row * cols + col + 1], col * tw, row * th, tw, th, tw, th, -3)
    end
  end
  -- Classic terrain is painted over the unexplored base map. Edge overlay
  -- files have power-of-two padding, which must not appear in the preview.
  local explored = Q.try(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures, map)
  local function padded(n)
    local size = 16
    while size < n do size = size * 2 end
    return size
  end
  for _, region in ipairs(type(explored) == "table" and explored or {}) do
    local rw, rh = tonumber(region.textureWidth), tonumber(region.textureHeight)
    local ox, oy = tonumber(region.offsetX), tonumber(region.offsetY)
    if rw and rh and ox and oy and rw > 0 and rh > 0 and type(region.fileDataIDs) == "table"
      and not region.isShownByMouseOver then
      local nc, nr = math.ceil(rw / tw), math.ceil(rh / th)
      if nc * nr <= 64 then
        for row = 0, nr - 1 do
          for col = 0, nc - 1 do
            local pw, ph = math.min(tw, rw - col * tw), math.min(th, rh - row * th)
            tile(region.fileDataIDs[row * nc + col + 1], ox + col * tw, oy + row * th,
              pw, ph, col == nc - 1 and padded(pw) or tw, row == nr - 1 and padded(ph) or th, -2)
          end
        end
      end
    end
  end
  return true
end

local function areaThumbnail(map, x, y, w, h, selected)
  U.rect(x, y, w, h, C.parch, "border", -4)
  if not mapPreview(map, x + 2, y + 2, w - 4, h - 4) then
    U.T("Map unavailable", x + 5, y + 10, w - 10, "small", C.ink, "CENTER")
  end
  if ns.art.kit() then
    U.slice(x, y, w, h, "icon", not selected and { 0.72, 0.68, 0.62, 1 } or nil, "border", 4, 1)
    if selected then Book.frame(U, x - 2, y - 2, w + 4, h + 4, { C.gold[1], C.gold[2], C.gold[3], 0.9 }, -1) end
    return
  end
  local edge, n = selected and C.accent or C.edgeSoft, selected and 2 or 1
  U.rect(x, y, w, n, edge, "border", -1)
  U.rect(x, y + h - n, w, n, edge, "border", -1)
  U.rect(x, y, n, h, edge, "border", -1)
  U.rect(x + w - n, y, n, h, edge, "border", -1)
end

local function paceName()
  local db = ns.db()
  if db.questKeepGrey and db.questOptional then return "Every quest" end
  if not db.questKeepGrey and not db.questOptional then return "Fastest" end
  return "Custom"
end

local function sectionInfo(section)
  if section.raid then return "Level " .. section.levels[1] .. "  |  Up to " .. section.raid .. " players" end
  return (section.category == "dungeon" and "Suggested levels " or "Levels ") .. section.levels[1] .. "-" .. section.levels[2]
end

local function runInfo(section)
  if not Q.planned(section.id) then return "Not planned" end
  local inLog, left = Q.runReadiness(section)
  return "Planned  |  " .. inLog .. " in log" .. (left > 0 and (", " .. left .. " to pick up") or "")
end

local function setPlans(list, on)
  for _, section in ipairs(Q.dungeons()) do Q.setPlanned(section.id, false) end
  for _, section in ipairs(list or {}) do Q.setPlanned(section.id, on) end
  ns.updateQuestSettings()
end

-- Which dungeon plan the setup lights: "all" (Plan every dungeon run, or every run planned),
-- "none", "recommended" (exactly Q.recommendedRuns()) or "picks", with the planned count. Only
-- runs you haven't outleveled count, as for the recommended ones, so Recommended stays lit as
-- you level past some of its runs.
local function dungeonState()
  local _, _, _, lvl = Q.rows()
  local all, planned, set, every = Q.dungeons(), 0, {}, true
  for _, section in ipairs(all) do
    local on = Q.planned(section.id)
    if not on then every = false end
    if on and (lvl or 1) <= section.levels[2] then planned, set[section.id] = planned + 1, true end
  end
  if ns.db().questDungeons or (#all > 0 and every) then return "all", planned end
  if planned == 0 then return "none", 0 end
  local recommended = Q.recommendedRuns()
  local same = #recommended == planned
  for _, section in ipairs(recommended) do if not set[section.id] then same = false end end
  return same and "recommended" or "picks", planned
end

-- The dungeon choices: Recommended, All, None (the setup card and Guides > Dungeons).
local DUNGEON_TIPS = { "Runs near your route or tied to your class quests: their pickups join your route.",
  "Plan every dungeon run: all their pickups join your route.",
  "Leave dungeon pickups out. Quests > Guides > Dungeons plans runs one by one." }
local function pickDungeons(i)
  local db = ns.db()
  if i == 1 then db.questDungeons = false; setPlans(Q.recommendedRuns(), true)
  elseif i == 2 then db.questDungeons = true; setPlans(Q.dungeons(), true)
  elseif i == 3 then db.questDungeons = false; setPlans(nil)
  else U.refresh() end
end
local function dungeonChoices(x, y, w)
  local state, planned = dungeonState()
  local labels, tips = { "Recommended", "All", "None" }, { DUNGEON_TIPS[1], DUNGEON_TIPS[2], DUNGEON_TIPS[3] }
  local lit = ({ recommended = 1, all = 2, none = 3 })[state]
  if state == "picks" then
    labels[4], tips[4], lit = "Your picks (" .. planned .. ")", "The runs you planned one by one.", 4
  end
  return U.segments(x, y, w, labels, lit, pickDungeons, tips)
end

local function show(key)
  sub = key
  U.refreshTop()
end

-- A guide's page (Guides), where Start this route switches to it: clicking a guide never switches
-- by itself. `from` = the sub-tab its Back button returns to ("route" for Other routes).
local pageFrom
-- The step buttons (Previous / Next / Show on map / Hide step window), one row at y inside the
-- step card (x 16 to W - 16), or on their own when there is no step.
local function stepButtons(current, x, y, w)
  local each = (w - 24) / 4
  U.btn("Previous step", x, y, each, function() ns.moveQuestStep(true) end)
  -- On a Dungeon ahead step, Next leaves the run out, so it says Skip (like the step window's).
  local choosing = current and current.step.type == "plan"
  local eliteAsk = current and current.step.type == "elite"
  local boss = current and current.step.type == "boss" and current.step == Q.autoStep()
  local skipBoss = boss and Q.bossSkipLabel(current.step)
  U.btn(choosing and "Skip run" or eliteAsk and "Skip" or skipBoss or (boss and "Mark defeated" or "Next step"), x + each + 8, y, each,
    function() ns.moveQuestStep(false, skipBoss) end, false,
    choosing and "The run stays out of your route. Guides > Dungeons can plan it later."
    or eliteAsk and "The guide passes this elite quest and the quests that need it." or nil)
  U.btn("Show on map", x + 2 * (each + 8), y, each, ns.showQuestStepOnMap, false,
    "Open the world map where the current step is.")
  local viewer = _G.LevelingCodexQuestViewer
  local shown = viewer and viewer:IsShown()
  U.btn(shown and "Hide step window" or "Show step window", x + 3 * (each + 8), y, each, function()
    if shown then ns.hideQuestViewer() else ns.showQuestViewer() end
    U.refresh()
  end, false, "Show or hide the quest step and arrow while you play.")
  return 22
end

-- The current step's card: the guide and its progress on top, the step, what to do (smaller), and
-- the step buttons along the bottom.
local function stepCard(row, y)
  local top = y
  y = y + 12
  local label = Q.autoStep() and "CURRENT STEP" or "STEP PREVIEW"
  local heading = U.T(label, 16, y, 128, "label", C.inkSoft)
  local passed, total = Q.stepProgress(row.section)
  local bar = total > 0 and not ns.db().noStepBar
  local guide = Q.plain(row.section.title) .. (bar and ("  -  " .. math.floor(passed * 100 / total) .. "%") or "")
  local section = U.T(guide, 148, y, W - 164, "small", C.inkSoft, "RIGHT")
  y = y + math.max(heading, section) + 2
  if bar then
    -- a thin bar under the heading row: how far into this guide you are
    K.bar(U, 16, y + 2, W - 32, passed, total, C.accent, 3)
  end
  y = y + 10
  local labelText = ns.questKindStyle(ns.questStepKind(row.step), row.step).label
  local file = ns.questIcon(row.step)
  if file then glyph(file, 16, y, 26) end
  badge(labelText, W - 112, y + 1, 96, nil, true)
  local titleHeight = U.T(Q.label(row.step), 52, y + 2, W - 176, "head", C.ink)
  y = y + math.max(28, titleHeight) + 6
  y = y + U.T(Q.detail(row.step, row.requiredFor, row == Q.current()), 16, y, W - 32, "small", C.ink) + 10
  y = y + stepButtons(row, 16, y, W - 32) + 12
  U.box(0, top, W, y - top, C.parch, C.edge)
  return y + 10
end

local function openStep(row, follow)
  Q.jump(row.section, not follow and row or nil)
  ns.showQuestViewer()
end

-- `still`: a step of a route you're only looking at (its page): hovering shows it, clicking does nothing.
local function drawRow(row, y, title, status, secondary, secondaryWidth, active, tip, follow, still, index)
  local clickable = not still
  local right = clickable and 26 or 12
  local titleWidth = W - 126 - right + 12 - (secondary and secondaryWidth + 12 or 0)
  local done = row.state == "done"
  local marker = active and C.gold or done and C.green or status == "Ready" and C.green or status == "Pickup" and C.gold or C.dim
  local text = active and C.gold or row.state == "pending" and C.light or C.dim
  local h1 = pill(status, 10, y + 7, 64, marker)
  local h2 = U.T(title, 114, y + 8, titleWidth, "body", text)
  seal(ns.questIcon(row.step), 85, y + 7, 16)
  local h3 = 0
  if secondary then
    h3 = U.T(secondary, W - right - secondaryWidth, y + 9, secondaryWidth, "small", C.dim, "RIGHT")
  end
  local height = math.max(32, math.max(h1 + 4, h2, h3) + 16)
  U.rect(0, y, W, height, (active or (index or 0) % 2 == 0) and C.panel or C.wash)
  U.rect(0, y + height - 1, W, 1, C.edgeSoft, "border")
  if active then U.rect(0, y, 3, height, C.edge, "border") end
  if clickable then U.chev(W - 20, y + math.floor((height - 12) / 2), 12, C.gold) end
  U.hit(0, y, W, height, title, tip or row.step.text, clickable and function() openStep(row, follow) end or nil)
  return y + height + 3
end

local function renderQueue(y, title, list, status, empty, tip, emptyTitle, emptyIcon)
  y = y + U.sectionTitle(title, y)
  if #list == 0 then return y + emptyState(y, emptyTitle or "Nothing here right now", empty, emptyIcon) end
  for i, row in ipairs(list) do
    local follow = row.section.side and status == "Pickup"
    y = drawRow(row, y, row.step.name, status, row.section.title, 136, false,
      follow and "Follow this class quest chain." or tip, follow, nil, i)
  end
  return y + 8
end

local TRACK = { 0.14, 0.21, 0.23, 1 }

-- A guide's tag: Current, Suggested, Side (an alternate route), Later, Done or Outleveled, with
-- its percentage for Current, Side and Later once you've started it.
local function guideTag(section, status, done, total)
  if total > 0 and done == total then return "Complete" end
  local tag = GUIDE_TAG[status]
  if section.alternate and (status == "open" or status == "later") then tag = "Side" end
  local pct = total > 0 and math.floor(done * 100 / total) or 0
  if pct > 0 and (tag == "Current" or tag == "Side" or tag == "Later") then tag = tag .. " " .. pct .. "%" end
  return tag
end

----------------------------------------------------------------------------
-- Guides
----------------------------------------------------------------------------

local function followGuide(section, phase)
  local bosses = phase == "inside" and Q.bossRows(section)
  local firstBoss = bosses and bosses[1]
  Q.jump(section, nil, phase, firstBoss and firstBoss.state ~= "filtered" and firstBoss or nil)
  ns.showQuestViewer()
end

local function showGuide(section, row, from)
  if from == nil and sub == "packs" then from = "packs" end
  if not librarySection then
    board.libraryScroll = (sub == "packs" or sub == "guides" and (guideView == "special" or guideView == "rep" or guideView == "holiday")) and U.scrollOffset() or nil
  end
  librarySection, pageFrom = section, from
  board.section, board.leg, board.stepPage, board.phase, board.bosses, board.bossPreview = nil, nil, 1, nil, nil, nil
  board.searchRow, board.phase = row, row and row.step.phase or nil
  board.specialStep = row and row.key or nil
  U.refreshTop()
  if board.specialScroll then
    U.scrollTo(board.specialScroll)
    board.specialScroll = nil
  end
end

-- Start this route / Start this guide: switch, say so, and show the route you're now on.
local function startGuide(section)
  local before = Q.current()
  -- A finished route has nothing to start: the guide would walk straight on to the next one.
  local status, done, total = Q.sectionStatus(section)
  if not section.side and status == "done" then
    ns.sayAs("quests", Q.plain(section.title) .. " is already finished: all " .. total .. " steps are done.")
    U.refreshTop()
    return
  end
  Q.jump(section)
  ns.showQuestViewer()
  local now = Q.current()
  if now and now.section == section then
    if not (before and before.section == section) then
      ns.sayAs("quests", "Now following " .. Q.plain(section.title) .. ".")
    end
    sub, librarySection, pageFrom = "route", nil, nil
  end
  U.refreshTop()
end

----------------------------------------------------------------------------
-- Quest log
----------------------------------------------------------------------------

-- Quest log cleanup: quests no guide uses and grey ones. Abandon takes two clicks; the second
-- must come within 5 seconds.
local confirmAbandon, confirmAt
-- Abandon all: the first click lists what it will take and asks; the list stays until Abandon
-- these or Cancel. Never in combat.
local abandonAllAsk = false
local function inCombat()
  return InCombatLockdown and InCombatLockdown() and true or false
end

local function abandonAll()
  if inCombat() then
    ns.sayAs("quests", "can't abandon quests in combat. Try again once the fight is over.")
    return
  end
  local list, done, names = Q.abandonAllList(), 0, {}
  for _, quest in ipairs(list) do
    if Q.abandon(quest.id) then
      done = done + 1
      names[#names + 1] = Q.plain(quest.title)
    end
  end
  abandonAllAsk = false
  if done == 0 then
    ns.sayAs("quests", "this client can't abandon quests from the Codex. Use the quest log.")
  else
    ns.sayAs("quests", "abandoned " .. done .. (done == 1 and " quest: " or " quests: ") .. table.concat(names, ", ") .. ".")
  end
end

local function renderAbandonAll(y)
  local list = Q.abandonAllList()
  if #list == 0 then
    abandonAllAsk = false
    return y
  end
  local fight = inCombat()
  if not abandonAllAsk then
    local b = U.btn("Abandon all (" .. #list .. ")", 0, y, 200, function()
      if inCombat() then
        ns.sayAs("quests", "can't abandon quests in combat. Try again once the fight is over.")
      else
        abandonAllAsk = true
      end
      U.refresh()
    end, false, "Abandon every quest below that nothing needs. You see the list and confirm first.")
    b.codexLabel = "Abandon all"
    U.T(fight and "Not in combat." or "Keeps quests a guide, chain, dungeon or attunement still needs.",
      212, y + 6, W - 212, "small", C.dim)
    return y + 32
  end
  local h = 96 + #list * 16
  U.box(0, y, W, h, C.panel, C.edgeSoft)
  local ly = y + 10
  ly = ly + U.T("ABANDON THESE " .. #list .. (#list == 1 and " QUEST?" or " QUESTS?"), 12, ly, W - 24, "body", C.gold) + 4
  for _, quest in ipairs(list) do
    U.T("- " .. Q.plain(quest.title) .. "  (" .. quest.reason .. ")", 18, ly, W - 36, "small", C.light)
    ly = ly + 16
  end
  ly = ly + U.T("Their progress is lost. You can pick most up again from their quest giver.",
    12, ly + 2, W - 24, "small", C.dim) + 8
  local go = U.btn(fight and "Not in combat" or ("Abandon these " .. #list), 12, ly, 200, function()
    abandonAll()
    U.refresh()
  end, not fight, "Abandon every quest in this list.")
  go.codexLabel = "Confirm abandon all"
  local no = U.btn("Cancel", 220, ly, 120, function()
    abandonAllAsk = false
    U.refresh()
  end)
  no.codexLabel = "Cancel abandon all"
  return math.max(y + h, ly + 30) + 8
end

local function renderCleanup(y)
  local unused = Q.unusedQuests()
  y = y + 6 + U.sectionTitle("Quest log cleanup", y + 6)
  if #unused == 0 then
    abandonAllAsk = false
    return y + emptyState(y, "Your quest log is tidy", "Every quest in it belongs to one of your guides, and none has gone grey.",
      "Interface\\GossipFrame\\VendorGossipIcon")
  end
  y = y + U.T("Quests no guide of yours uses, and grey quests that give little XP. Abandoning one frees log space.",
    0, y, W, "small", C.dim) + 6
  y = renderAbandonAll(y)
  for _, quest in ipairs(unused) do
    local name = Q.plain(quest.title)
    U.rect(0, y, W, 36, C.wash)
    U.rect(0, y + 35, W, 1, C.edgeSoft, "border")
    U.T(name, 12, y + 4, W - 190, "body", C.light)
    U.T(quest.keep and (quest.reason .. ": kept, " .. quest.keep) or quest.reason, 12, y + 20, W - 190, "small", C.dim)
    local armed = confirmAbandon == quest.id and GetTime() - (confirmAt or 0) < 5
    local b = U.btn(armed and "Click again" or "Abandon", W - 164, y + 7, 160, function()
      if confirmAbandon == quest.id and GetTime() - (confirmAt or 0) < 5 then
        confirmAbandon = nil
        if Q.abandon(quest.id) then ns.sayAs("quests", "abandoned " .. name .. ".")
        else ns.sayAs("quests", "this client can't abandon quests from the Codex. Use the quest log.") end
      else
        confirmAbandon, confirmAt = quest.id, GetTime()
      end
      U.refresh()
    end, armed, "Abandon this quest. Click twice to confirm.")
    b.codexLabel = armed and "Click again to abandon" or ("Abandon " .. name)
    y = y + 38
  end
  return y
end

-- A quest's level in the client's difficulty colour (grey to red), else dim.
local function levelInk(level)
  local c = type(level) == "number" and level > 0 and Q.try(GetQuestDifficultyColor, level)
  if type(c) == "table" and type(c.r) == "number" then return { c.r, c.g, c.b, 1 } end
  return C.dim
end

-- Objective progress as done, total: counts where the log gives them, else finished rows.
local function objectiveTally(entry)
  local done, total = 0, 0
  for _, o in ipairs(entry.objectives or {}) do
    local need, have = tonumber(o.numRequired), tonumber(o.numFulfilled)
    if need and need > 0 then
      total, done = total + need, done + math.min(need, have or 0)
    else
      total = total + 1
      if o.finished == true or o.finished == 1 then done = done + 1 end
    end
  end
  return done, total
end

local WARN = { 1, 0.62, 0.25, 1 }
local function renderActive(y)
  local active, pinned = {}, {}
  for id in pairs(Q.logEntries()) do active[#active + 1] = id end
  -- ready first, then by level, then by name
  table.sort(active, function(a, b)
    local ea, eb = Q.log(a), Q.log(b)
    local ra, rb = not Q.incomplete(a), not Q.incomplete(b)
    if ra ~= rb then return ra end
    local la, lb = tonumber(ea.level) or 0, tonumber(eb.level) or 0
    if la ~= lb then return la < lb end
    return a < b
  end)
  for _, id in ipairs(Q.pins()) do pinned[id] = true end
  local count, max = Q.logCapacity()
  y = y + U.sectionTitle("Active quests" .. (max and (" (" .. count .. "/" .. max .. ")") or ""), y)
  if max and max > 0 then
    -- how full the log is: orange with two slots or fewer left
    local tight = count >= max - 2
    K.bar(U, 0, y, W, math.min(count, max - 0.01), max, tight and WARN or C.accent, 4)
    y = y + 8 + U.T(tight and ("Your log is nearly full: " .. math.max(0, max - count) .. " slots left.")
      or (max - count .. " free slots in your log."), 0, y + 8, W, "small", tight and WARN or C.dim) + 8
  end
  if #active == 0 then
    return y + emptyState(y, "Your quest log is empty", "Pick up a quest and it shows here with its progress.",
      "Interface\\GossipFrame\\AvailableQuestIcon")
  end
  -- One quest-log row per quest: a ! or ?, its level, name and state, its objectives as a bar, then
  -- small Show and Track buttons (their codexLabels keep the quest name: "Show X", "Track X" / "Untrack X").
  for i, id in ipairs(active) do
    local entry = Q.log(id)
    local row = Q.questMatch(id)
    local name = Q.plain(entry.title or (row and row.step.name) or ("Quest " .. id))
    local open = Q.incomplete(id)
    local h = 44
    U.rect(0, y, W, h, (pinned[id] or i % 2 == 0) and C.panel or C.wash)
    U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
    if pinned[id] or not open then U.rect(0, y, 3, h, not open and C.green or C.gold, "border", 1) end
    glyph("Interface\\GossipFrame\\" .. (open and "AvailableQuestIcon" or "ActiveQuestIcon"), 10, y + 13, 16)
    local level = tonumber(entry.level)
    if level and level > 0 then U.T(tostring(level), 30, y + 7, 26, "small", levelInk(level), "CENTER") end
    local _, title = U.T(name, 60, y + 6, W - 360, "body", row and C.light or C.dim)
    if title.SetWordWrap then title:SetWordWrap(false) end
    local done, total = objectiveTally(entry)
    if not open then
      U.T("Ready to turn in", 60, y + 25, W - 360, "small", C.green)
    elseif total > 0 then
      progressBar(60, y + 30, W - 430, done, total)
      U.T(done .. " / " .. total, W - 362, y + 25, 64, "small", C.dim, "RIGHT")
    else
      U.T("In progress", 60, y + 25, W - 360, "small", C.dim)
    end
    local state = not open and "Ready" or pinned[id] and "Tracked" or not row and "Not in your guide" or nil
    if state then U.T(state, W - 290, y + 15, 114, "small", not open and C.green or pinned[id] and C.accent or C.dim, "RIGHT") end
    if row then
      U.btn("Show", W - 168, y + 11, 76, function()
        Q.followQuest(row)
        ns.showQuestViewer()
      end, false, "Follow the matching guide step.").codexLabel = "Show " .. name
    end
    if open then
      U.btn(pinned[id] and "Untrack" or "Track", W - 84, y + 11, 80, function()
        if Q.togglePin(id) then ns.questRefresh() else ns.sayAs("quests", "you can track up to three quests.") end
      end, pinned[id], "Keep this quest's progress in the step window.").codexLabel = (pinned[id] and "Untrack " or "Track ") .. name
    end
    y = y + h + 2
  end
  return y + 8
end

----------------------------------------------------------------------------
-- Step
----------------------------------------------------------------------------

-- Step tools come in three tooled cards (this step, finding your way, help), each with its own
-- heading and icon, so the page reads as groups rather than a column of buttons.
local function toolCard(y, title, icon, body)
  local x, w = 12, W - 24
  local top = y
  seal("Interface\\Icons\\" .. icon, x + 2, y + 12, 18)
  U.T(title, x + 32, y + 15, w - 32, "label", C.gold)
  y = body(x, y + 42, w)
  local h = y - top + 10
  U.box(0, top, W, h, C.panel, C.edgeSoft)
  U.rect(x, top + 36, w, 1, { C.gold[1], C.gold[2], C.gold[3], 0.25 }, "border")
  return top + h + 10
end

local function renderStepView(current, selected, y)
  local choices = (current and (current.step.type == "plan" or current.step.type == "elite" or Q.awayGiver(current) or Q.repSkip(current))) or Q.readyRun() or Q.relatedGuide()
  if choices then
    y = toolCard(y, "THIS STEP", "INV_Misc_Note_01", function(x, y, w)
      local half = (w - 8) / 2
      if current and current.step.type == "plan" then
        U.btn("Plan " .. current.step.name, x, y, half, function() ns.planQuestRun(current.step.dungeon, true) end, true,
          "The run and its quests join your route, and the guide says when to find a group.")
        U.btn("Skip this run", x + half + 8, y, half, function() ns.planQuestRun(current.step.dungeon, false) end, false,
          "The run stays out of your route. Guides > Dungeons can plan it later.")
        y = y + 34
      end
      -- Elite quest ahead: the same choice as the step window's Take it / Skip (controller players act here).
      if current and current.step.type == "elite" then
        U.btn("Take it", x, y, half, function() ns.chooseEliteQuest(current.step.eliteQuest, true) end, true,
          "The quest stays on your route. Bring a group or a strong partner for " .. (current.step.elite or "the elite") .. ".")
        U.btn("Skip it", x + half + 8, y, half, function() ns.moveQuestStep(false) end, false,
          "The guide passes this quest and the quests that need it. Previous step asks again.")
        y = y + 34
      end
      local away = Q.awayGiver(current)
      if away then
        U.btn("Skip " .. away, x, y, w, ns.skipAwayGiver, true,
          "The guide goes on without this escort. Previous step brings it back.")
        y = y + 34
      end
      local repSkip = Q.repSkip(current)
      if repSkip then
        U.btn(repSkip, x, y, w, ns.skipRepLocked, true,
          "The guide goes on. The step returns when you have the reputation and are near the NPC again.")
        y = y + 34
      end
      local run, _, runs = Q.readyRun()
      if run then
        -- The ready runs, best fit for your level first; Not now sets the best one aside.
        for i = 1, math.min(#runs, 3) do
          local r = runs[i]
          local width = i == 1 and half or w
          U.btn("Run " .. r.section.title, x, y, width, function()
            Q.jump(r.section)
            ns.showQuestViewer()
          end, i == 1, (i == 1 and "Best fit for your level. " or "Also ready. ") .. ns.questCount(r.inLog)
            .. " in your log, outdoor pickups done. Find a group, then follow its checklist.")
          if i == 1 then
            U.btn("Not now", x + half + 8, y, half, function() ns.restQuestRun(run) end, false,
              "Set " .. Q.plain(run.title) .. " aside for " .. Q.RUN_REST_LEVELS .. " levels and suggest the next run.")
          end
          y = y + 34
        end
      end
      local related = Q.relatedGuide()
      if related then
        U.btn("Plan " .. related.title, x, y, w, function() ns.openQuestGuide(related) end, false,
          "Check the pickups, prerequisites, and turn-ins for this guide.")
        y = y + 34
      end
      return y - 6
    end)
  end
  y = toolCard(y, "FIND YOUR WAY", "INV_Misc_Map_01", function(x, y, w)
    local half, first = (w - 8) / 2, x
    if ns.art.kit() then half = (w - 16) / 3 end -- three in a row
    if selected and selected.side then
      U.btn("Return to leveling", x, y, half, function()
        Q.returnToRoute()
        ns.showQuestViewer()
      end, false, "Go back to your leveling route. Detour quest progress comes from the game.")
    else
      U.btn("Resume active quest", x, y, half, function()
        if Q.resumeActive() then ns.showQuestViewer()
        else ns.sayAs("quests", "no active route quest to resume.") end
      end, false, "Resume a quest from your log, preferring your current zone. Required earlier quests are kept.")
    end
    local pointing = ns.pointingToFlightMaster()
    U.btn(pointing and "Back to the step" or "Nearest flight master", x + half + 8, y, half, ns.pointToFlightMaster, pointing,
      "Point the arrow at the closest flight master on your continent, until you open a flight map or press this again.")
    if ns.art.kit() then x = x + 2 * (half + 8) else y, half = y + 34, w end
    U.btn("Find my place", x, y, half, ns.questResync, false,
      "The guide keeps your step between sessions. If it doesn't match your quests, this works your place out again from your quest log and where you stand.")
    y = y + 30
    return y + U.T("Lost your place after a break? Find my place works it out again from your quest log and where you stand.",
      first, y + 2, w, "small", C.dim) + 2
  end)
  if ns.services then
    y = toolCard(y, "FIND THE NEAREST", "INV_Misc_Spyglass_02", function(x, y, w)
      local SF = ns.services
      local cur = SF.current()
      local third = (w - 16) / 3
      if ns.questErrand and ns.questErrand() then
        U.btn("Back to my step", x, y, w, function() SF.stop(true) end, false, "The arrow leads to your guide step again.")
        y = y + 30
      end
      for i, kind in ipairs(SF.kinds()) do
        local col = (i - 1) % 3
        local lit = cur and cur.kind == kind.key
        local bx, bw = x + col * (third + 8), third
        if ns.art.kit() then
          -- each with its own mark, set in a rim before the button
          local mark = U.icon(kind.alt or "INV_Misc_Map_01", bx, y, 22)
          mark:EnableMouse(false)
          if kind.icon and ns.art.hasFile(kind.icon) and mark.tex:SetTexture(kind.icon) ~= false then
            mark.tex:SetTexCoord(0, 1, 0, 1)
            mark.wholeArt = true -- (a map symbol has no border to trim; the next use trims again)
          end
          bx, bw = bx + 27, third - 27
        end
        local b = U.btn(kind.label, bx, y, bw, function() SF.find(kind) end, lit,
          (kind.tip and (kind.tip .. " ") or "") .. "The arrow leads to the closest one; press again for the next closest.")
        if b then b.codexLabel = "Find " .. kind.label end
        if col == 2 then y = y + 30 end
      end
      if #SF.kinds() % 3 ~= 0 then y = y + 30 end
      return y + U.T("The step window's Find button (the magnifying glass) opens the same list, with distances.",
        x, y + 2, w, "small", C.dim) + 2
    end)
  end
  y = toolCard(y, "HELP", "INV_Misc_QuestionMark", function(x, y, w)
    local half = (w - 8) / 2
    if current then
      U.btn("Report this step", x, y, half, ns.reportQuestStep, false,
        "Copy what the guide sees about this step (your position, quest log and the step) to send with a bug report.")
    end
    U.btn("Copy recorder log", x + half + 8, y, half, function() ns.questRecord("copy") end)
    y = y + 30
    return y + U.T("Something wrong with a step? Report this step copies what the guide sees, ready to send.",
      x, y + 2, w, "small", C.dim) + 2
  end)
  return y
end

----------------------------------------------------------------------------
-- Party: each member's guide, step, live goal and when you last heard from them, Follow their
-- guide, the quests one of you has and the other doesn't (Ask to share / Share), and the party
-- switches (QuestParty.lua).
----------------------------------------------------------------------------

-- Where a member is, on the parchment card: dark green on your step, dark orange behind you, the
-- theme's accent ahead, soft ink otherwise (the step window's light colours fade on parchment).
local STATUS_INK = { same = { 0.12, 0.45, 0.12 }, behind = { 0.62, 0.27, 0.04 } }

local function heardText(seconds)
  seconds = math.floor(seconds or 0)
  if seconds < 10 then return "heard just now" end
  if seconds < 60 then return "heard " .. seconds .. " s ago" end
  return "heard " .. math.floor(seconds / 60) .. " min ago"
end

local function questLines(y, heading, list, button, tip, label, onClick)
  if not list or #list == 0 then return y end
  y = y + U.T(heading .. " (" .. #list .. ")", 16, y, W - 32, "label", C.inkSoft) + 4
  for _, q in ipairs(list) do
    U.T(q.title, 28, y + 5, W - 200, "body", C.ink)
    U.btn(button, W - 16 - 150, y, 150, function() onClick(q.id) end, false, tip).codexLabel = label(q)
    y = y + 28
  end
  return y + 2
end

local function memberCard(r, y)
  local top = y
  y = y + 10
  local name = ns.partyName(r.name)
  local head = name .. (r.level and (" (" .. r.level .. ")") or "") .. (r.className and (" " .. r.className) or "")
    .. (r.leader and ", party leader" or "")
  local color = STATUS_INK[r.status] or (r.status == "ahead" and C.accent) or C.inkSoft
  local h = U.T(head, 16, y, W - 200, "head", C.ink)
  U.T(r.where, W - 196, y + 2, 180, "small", color, "RIGHT")
  y = y + h + 4
  if r.codex then
    y = y + U.T(r.guide .. ": " .. Q.plain(r.label or ""), 16, y, W - 32, "body", C.ink) + 2
    local note = (r.goal ~= "" and (Q.plain(r.goal) .. "  -  ") or "") .. heardText(r.heard)
    y = y + U.T(note, 16, y, W - 32, "small", C.inkSoft) + 8
    -- Help <name>: the step window follows their step (even one your route has passed) and shows
    -- what they still need; their quests and goals come from their Codex.
    if r.helping then
      U.btn("Stop helping " .. name, 16, y, W - 32, function() ns.partyStopHelp(); U.refreshTop() end, false,
        "Your step window goes back to your own step.")
    else
      U.btn("Help " .. name, 16, y, W - 32, function() ns.partyHelp(r.name); U.refreshTop() end, false,
        "Your step window follows the step " .. name .. " is on, even one you've passed, and shows what they still need."
          .. " Your own place in the route stays where it is: Next goes back to it.")
    end
    y = y + 32
    local needs = ns.partyNeeds(r.name)
    if #needs > 0 then
      y = y + U.T(name .. " still needs (" .. #needs .. " quests)", 16, y, W - 32, "label", C.inkSoft) + 4
      for n, q in ipairs(needs) do
        if n > 8 then
          y = y + U.T("... and " .. (#needs - 8) .. " more.", 28, y, W - 44, "small", C.inkSoft) + 4
          break
        end
        local open = {}
        for _, obj in ipairs(q.objectives) do
          if not obj.finished then open[#open + 1] = Q.plain(obj.text) end
        end
        local state = q.ready and "ready to turn in" or (#open > 0 and table.concat(open, ", ") or "in progress")
        y = y + U.T(Q.plain(q.title), 28, y, W - 44, "body", C.ink) + 1
        y = y + U.T(state, 40, y, W - 56, "small", q.ready and STATUS_INK.same or C.inkSoft) + 5
      end
      y = y + 4
    end
    local mine = Q.routeRow()
    local follow = r.section and not (mine and mine.section == r.section)
    local show = r.status ~= "same" and ns.partyCanShow(r.name)
    local half = (W - 40) / 2
    if show then
      U.btn("Show " .. name .. "'s step", 16, y, follow and half or W - 32, function() ns.partyShowStep(r.name) end, false,
        "Your step window shows the step " .. name .. " is on, as Back does: your own place in the route stays where it is.")
    end
    if follow then
      U.btn("Follow " .. name .. "'s guide", show and (24 + half) or 16, y, show and half or W - 32, function() ns.partyFollow(r.name) end, false,
        "Switch your guide to " .. r.guide .. ", where " .. name .. " is. Your own progress comes from your quest log.")
    end
    if show or follow then y = y + 32 end
    local have, lack = ns.partyQuestDiff(r.name)
    y = questLines(y, name .. " has, you don't", have, "Ask to share",
      "Asks " .. name .. "'s Codex to offer you this quest. The game asks you to accept it.",
      function(q) return "Ask " .. name .. " to share " .. q.title end,
      function(id) ns.partyAskShare(r.name, id) end)
    y = questLines(y, "You have, " .. name .. " doesn't", lack, "Share",
      "Offers this quest to your party. If " .. name .. " has done it already, the game says so.",
      function(q) return "Share " .. q.title end, ns.partyShare)
  else
    y = y + U.T(r.offline and (name .. " is offline.")
      or (name .. " needs the Quest Codex to share a step, with Settings > Show my party's steps on."),
      16, y, W - 32, "small", C.inkSoft) + 8
  end
  U.box(0, top, W, y - top + 4, C.parch, C.edge)
  return y + 14
end

----------------------------------------------------------------------------
-- Guide setup: a new character gets an offer in the step window. Options opens
-- the four focused groups at any time; session UI state never requires SavedVariables.
----------------------------------------------------------------------------

local setupOpen = false

function ns.questSetupDue()
  return not ns.db().questSetupDone and (UnitLevel("player") or 1) <= 5
end

function ns.openQuestSetup()
  setupOpen, sub, board.option = true, "options", "route"
  ns.openTab("quests")
  U.refreshTop()
end

----------------------------------------------------------------------------
-- The tab
----------------------------------------------------------------------------

-- The board uses the same pooled widgets and controller tagging as every other tab.
-- This local coordinate space keeps the rail separate from the selected page.
local rootUI = U
-- The Quests tab is bound like the Journey: leather under everything, cards as tooled dark panels or
-- sheets of the Journey's paper with its corners, drawn as textures (a card frame would sit under the
-- leather). external UI keeps its own cards.
local L_PANEL = -2
local bookOn = K.on
local function bookBox(x, y, w, h, fill, edge) return K.box(rootUI, x, y, w, h, fill, edge) end

local function pageUI(x, y, width)
  local out = K.view(rootUI, x, y, width)
  out.entry, out.scrollTo = rootUI.entry, rootUI.scrollTo
  out.questSearch = function(a, b, ...) return rootUI.questSearch(x + a, y + b, ...) end
  out.questButtonOptions = function(b, a, w) return rootUI.questButtonOptions(y + b, x + a, w) - y end
  return out
end

local function lineText(text, x, y, w, kind, color, justify)
  local h, fs = U.T(Q.plain(text), x, y, w, kind, color, justify)
  if fs.SetWordWrap then fs:SetWordWrap(false) end
  return h, fs
end

local function excerpt(text, n)
  text = Q.plain(text):gsub("%s+", " ")
  return #text > n and (text:sub(1, n - 3):gsub("%s+%S*$", "") .. "...") or text
end

-- Every Quests page opens the same way: a gold label, the page's heading and a rule under them;
-- on the right one tag and/or the way back (150 px). Content starts at the returned y.
local BACK_W = K.BACK_W
local function header(label, title, back, onBack, tag, tagColor)
  return K.header(U, W, label, Q.plain(title), back, onBack, tag, tagColor)
end

-- A row of buttons sharing the width evenly, 8 px apart: { label, onClick, on, tip, codexLabel }.
local function actions(y, list) return K.actions(U, W, y, list) end

-- Menu cards, two to a row, all one size: an icon, a title, a line under it, an optional figure on
-- the right and a chevron. `cards` = { { key, title, text, icon (full path), value, tip, codexLabel } }.
local MENU_H = 112
local function menuCards(cards, y, onPick, h)
  h = h or MENU_H
  local each = (W - 12) / 2
  for i, card in ipairs(cards) do
    local x, top = ((i - 1) % 2) * (each + 12), y + math.floor((i - 1) / 2) * (h + 12)
    U.box(x, top, each, h, C.panel, C.edgeSoft)
    glyph(card[4], x + 14, top + 14, 28)
    local gold = C.gold
    Book.frame(U, x + 11, top + 11, 34, 34, { gold[1], gold[2], gold[3], 0.6 })
    if card[5] then U.T(tostring(card[5]), x + each - 94, top + 14, 66, "head", C.gold, "RIGHT") end
    U.chev(x + each - 24, top + 16, 12, C.gold)
    lineText(card[2], x + 14, top + h - 54, each - 28, "head", C.light)
    lineText(card[3], x + 14, top + h - 28, each - 28, "small", C.dim)
    U.hit(x, top, each, h, card[2], card[6], function() onPick(card[1]) end, card[7] or card[2])
  end
  return math.ceil(#cards / 2) * (h + 12)
end

local function disc(x, y, size, color)
  local t = U.rect(x, y, size, size, color, "border", 2, "questDisc")
  local file = ns.art.FILES.circle
  if ns.art.hasFile(file) and t:SetTexture(file) ~= false then
    t:SetTexCoord(0, 1, 0, 1)
    t:SetVertexColor(ns.rgba(color))
  end
end

local function meter(x, y, value)
  if ns.art.kit() then
    -- a ring of brass studs, lit as the chapter fills
    for i = 1, 24 do
      local a = (i / 24) * math.pi * 2 - math.pi / 2
      local lit = i <= value * 24
      Book.piece(U, "gem", x + math.cos(a) * 24 - 4, y + math.sin(a) * 24 - 4, 8, 8,
        lit and { C.gold[1], C.gold[2], C.gold[3], 1 } or { 0.42, 0.38, 0.3, 0.55 }, "border", 2)
    end
    U.T(math.floor(value * 100) .. "%", x - 20, y - 7, 40, "small", C.light, "CENTER")
    return
  end
  for i = 1, 24 do
    local a = (i / 24) * math.pi * 2 - math.pi / 2
    disc(x + math.cos(a) * 23 - 2, y + math.sin(a) * 23 - 2, 4, i <= value * 24 and C.accent or C.edgeSoft)
  end
  U.T(math.floor(value * 100) .. "%", x - 20, y - 7, 40, "small", C.light, "CENTER")
end

local function legsFor(rows, section)
  local legs, leg, last = {}, nil, nil
  for _, row in ipairs(rows) do
    if row.section == section and row.state ~= "filtered" then
      local map = row.step.map or section.zone
      if not leg or map ~= last then
        leg = { map = map, rows = {}, name = areaName(map, section) }
        legs[#legs + 1], last = leg, map
      end
      leg.rows[#leg.rows + 1] = row
    end
  end
  return legs
end

local function prepareBoard(rows, section)
  local legs, active = legsFor(rows, section), Q.routeRow()
  local activeLeg = 1
  for i, leg in ipairs(legs) do
    for _, row in ipairs(leg.rows) do if row == active then activeLeg = i end end
  end
  if board.section ~= section then
    board.section, board.leg, board.areaPage, board.stepPage, board.expanded = section, nil, nil, 1, false
  end
  if board.searchRow then
    for i, leg in ipairs(legs) do
      for n, row in ipairs(leg.rows) do
        if row == board.searchRow then
          board.leg, board.stepPage, board.searchRow = i, math.floor((n - 1) / 6) + 1, nil
          break
        end
      end
    end
  end
  local selected = math.min(board.leg or activeLeg, math.max(1, #legs))
  return legs, selected, activeLeg
end

local function pager(y, n, size, key, label)
  local pages = math.max(1, math.ceil(n / size))
  board[key] = math.max(1, math.min(board[key] or 1, pages))
  if pages > 1 then
    if board[key] > 1 then U.btn("<", 0, y, 34, function() board[key] = board[key] - 1; U.refreshTop() end).codexLabel = "Previous " .. label .. " page" end
    U.T("Page " .. board[key] .. " / " .. pages, 42, y + 5, W - 84, "small", C.dim, "CENTER")
    if board[key] < pages then U.btn(">", W - 34, y, 34, function() board[key] = board[key] + 1; U.refreshTop() end).codexLabel = "Next " .. label .. " page" end
  end
  return (board[key] - 1) * size + 1, pages > 1 and 32 or 0
end

local function specialSteps(rows, section, y, preview)
  local actionX, stepX, statusX = 34, 126, W - 184
  U.rect(0, y, W, 26, C.panel)
  U.T("ACTION", actionX, y + 6, 80, "label", C.gold)
  U.T("STEP", stepX, y + 6, statusX - stepX - 12, "label", C.gold)
  U.T("STATUS", statusX, y + 6, 172, "label", C.gold)
  y = y + 28
  local current = Q.current()
  local count = 0
  for _, row in ipairs(rows) do
    if row.section == section and row.state ~= "filtered" then
      count = count + 1
      local step = row.step
      local style = ns.questKindStyle(ns.questStepKind(step), step)
      local status = step.quest and Q.questStatus(row) or STATUS[row.state] or "Details"
      local title = Q.plain(step.name or Q.label(step))
      local selected = row.key == board.specialStep
      if board.searchRow == row then
        board.specialScroll, board.searchRow = y, nil
      end
      local lit = selected or current == row
      local statusColor = (row.state == "done" or status == "Available" or status == "Ready to turn in") and C.green
        or (row.state == "blocked" or status == "Pick up quest first") and C.gold or C.dim
      local h = math.max(
        U.T(style.label, actionX, y + 10, 80, "small", style.color),
        U.T(title, stepX, y + 9, statusX - stepX - 16, "body", lit and C.gold or C.light),
        pill(status, statusX, y + 8, 160, statusColor) + 4) + 18
      h = math.max(h, 36)
      U.rect(0, y, W, h, (lit or count % 2 == 0) and C.panel or C.wash)
      U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
      U.rect(0, y, 3, h, lit and C.gold or { style.color[1], style.color[2], style.color[3], 0.55 }, "border", 1)
      seal(ns.questIcon(step), 10, y + 10, 14)
      U.hit(0, y, W, h, title, status, function()
        if not preview then openStep(row); return end
        board.specialStep = not selected and row.key or nil
        U.refresh()
      end, title)
      y = y + h + 2
      if preview and selected then
        local top = y
        y = y + U.T(Q.detail(step, row.requiredFor), 12, y + 8, W - 24, "small", C.light) + 16
        if Q.guideEnabled() and Q.sectionStatus(section) == "current" then
          U.btn("View in step window", 12, y, 160, function() openStep(row) end)
          y = y + 28
        end
        U.box(0, top, W, y - top, C.panel, C.edgeSoft)
        y = y + 4
      end
    end
  end
  if count == 0 then y = y + U.T("No steps are available in this guide.", 8, y + 8, W - 16, "body", C.dim) + 16 end
  return y
end

-- Two arrows round "3 / 9" at the right end of a line; key names what they turn.
local function turner(y, at, n, onTurn, previous, following)
  if n < 2 then return 0 end
  local w = 108
  if at > 1 then U.btn("<", W - w, y, 28, function() onTurn(at - 1) end).codexLabel = previous end
  U.T(at .. " / " .. n, W - w + 28, y + 5, w - 56, "small", C.dim, "CENTER")
  if at < n then U.btn(">", W - 28, y, 28, function() onTurn(at + 1) end).codexLabel = following end
  return w + 10
end

local function areaCards(rows, section, y, preview)
  if section.category == "special" then
    if not preview then
      U.pinListAction("Back to route", function() board.expanded = false; U.refreshTop() end)
    end
    return specialSteps(rows, section, y, preview)
  end
  local legs, selected = prepareBoard(rows, section)
  local leg = legs[selected]
  if not preview then
    y = header("AREA STEPS", leg and leg.name or "Area steps", "Back to route", function() board.expanded = false; U.refreshTop() end)
    U.btn(allSteps and "Hide finished" or "Show finished", W - BACK_W, y, BACK_W, function()
      allSteps, board.stepPage = not allSteps, 1; U.refreshTop()
    end, allSteps).codexLabel = allSteps and "Hide finished" or "Show all steps"
    y = y + U.T(Q.plain(section.title), 0, y + 4, W - BACK_W - 12, "small", C.dim) + 18
  else
    local used = turner(y, selected, #legs, function(i) board.leg, board.stepPage = i, 1; U.refreshTop() end,
      "Previous guide area", "Next guide area")
    y = y + math.max(26, U.T(leg and ("Area: " .. leg.name) or "Area steps", 0, y, W - used, "head", C.gold) + 8)
  end
  local list = {}
  for _, row in ipairs(leg and leg.rows or {}) do
    if allSteps or preview or row.state == "pending" or row == Q.current() then list[#list + 1] = row end
  end
  -- the page turns under the cards, so they stay where they are from page to page
  local pages = math.max(1, math.ceil(#list / 6))
  board.stepPage = math.max(1, math.min(board.stepPage or 1, pages))
  local first = (board.stepPage - 1) * 6 + 1
  local cards = math.max(1, math.ceil(math.min(6, #list - first + 1) / 2)) * 108
  local _, ph = pager(y + cards, #list, 6, "stepPage", "steps")
  local each = (W - 12) / 2
  for i = first, math.min(first + 5, #list) do
    local row, index = list[i], i - first
    local x, top = (index % 2) * (each + 12), y + math.floor(index / 2) * 108
    local style = ns.questKindStyle(ns.questStepKind(row.step), row.step)
    local isCurrent = row == Q.current()
    U.box(x, top, each, 96, C.panel, isCurrent and C.accent or C.edgeSoft)
    U.rect(x + 1, top + 1, 3, 94, { style.color[1], style.color[2], style.color[3], 0.8 }, "border", 1)
    seal(ns.questIcon(row.step), x + 14, top + 12, 18)
    U.T(style.label, x + 42, top + 14, each - 54 - (isCurrent and 62 or 0), "small", style.color)
    if isCurrent then pill("Now", x + each - 58, top + 10, 46, C.gold) end
    local _, title = U.T(excerpt(row.step.name or Q.label(row.step), 58), x + 14, top + 38, each - 26, "body", isCurrent and C.gold or C.light)
    title.codexLabel = Q.label(row.step)
    local status = row.step.quest and Q.questStatus(row) or STATUS[row.state] or "Details"
    local statusColor = (row.state == "done" or status == "Ready to turn in") and C.green
      or (row.state == "blocked" or status == "Pick up quest first") and C.gold or C.dim
    pill(status, x + 14, top + 70, math.min(each - 28, math.max(64, #status * 6 + 20)), statusColor)
    local why = Q.reason(row)
    U.hit(x, top, each, 96, Q.label(row.step), (why and why .. "\n" or "") .. Q.detail(row.step), not preview and function() openStep(row) end or nil)
  end
  if #list == 0 then U.T("No remaining steps in this area. Show finished to review it.", 0, y, W, "body", C.dim) end
  return y + cards + ph
end

local function journey(rows, selected, current)
  if not selected then
    local y = header("YOUR ADVENTURE", "Choose a route to begin")
    U.btn("Explore routes", 0, y, W, function() sub, librarySection = "guides", nil; U.refreshTop() end, true)
    y = y + 40
    stepButtons(nil, 0, y, W)
    U.btn("Step tools", 0, y + 34, BACK_W, function() sub = "step"; U.refreshTop() end).codexLabel = "Step"
    return y + 64
  end
  local legs, chosen, activeLeg = prepareBoard(rows, selected)
  if board.expanded then return areaCards(rows, selected, 0, false) end
  local leg = legs[chosen]
  local passed, total = Q.stepProgress(selected)
  local top = header("YOUR ADVENTURE", "Where to next?", nil, nil, total > 0 and passed == total and "Complete" or "Following")
  local own = ns.art.kit()
  local height = own and 172 or 156
  U.box(0, top, W, height, C.panel, C.edgeSoft)
  lineText(selected.title, 14, top + 10, W - 92, "head", C.light)
  U.T("Levels " .. selected.levels[1] .. "-" .. selected.levels[2] .. "  |  " .. passed .. " / " .. total .. " steps passed",
    14, top + 34, W - 112, "small", C.dim)
  meter(W - 38, top + 32, total > 0 and passed / total or 0)
  local areaPage = board.areaPage or math.floor((chosen - 1) / 3)
  areaPage = math.max(0, math.min(areaPage, math.max(0, math.ceil(#legs / 3) - 1)))
  if areaPage > 0 then U.btn("<", own and W - 122 or 14, own and top + 20 or top + 55, 24, function() board.areaPage = areaPage - 1; U.refresh() end).codexLabel = "Previous areas page" end
  if (areaPage + 1) * 3 < #legs then U.btn(">", own and W - 92 or W - 38, own and top + 20 or top + 55, 24, function() board.areaPage = areaPage + 1; U.refresh() end).codexLabel = "Next areas page" end
  local cell = (W - 28) / (own and math.max(2, math.min(3, #legs)) or 3)
  if own then
    -- the road from land to land, in brass studs
    for i = 1, math.min(3, #legs) - 1 do
      local x = 14 + i * cell
      for d = -2, 2 do
        local s = d == 0 and 9 or 5
        Book.piece(U, "gem", x + d * 8 - s / 2, top + 95 - s / 2, s, s, { C.gold[1], C.gold[2], C.gold[3], legs[areaPage * 3 + i + 1] and 0.9 or 0.25 }, "border", 1)
      end
    end
  else
    U.rect(14 + cell / 2, top + 91, cell * 2, 2, C.edgeSoft)
  end
  for slot = 1, 3 do
    local index = areaPage * 3 + slot
    local area = legs[index]
    if area then
      local cx = 14 + (slot - 0.5) * cell
      if own then areaThumbnail(area.map, cx - cell / 2 + 26, top + 62, cell - 52, 68, index == chosen)
      else areaThumbnail(area.map, cx - 39, top + 68, 78, 48, index == chosen) end
      lineText(area.name, cx - cell / 2 + 4, top + (own and 135 or 120), cell - 8, "small", index == chosen and C.gold or C.light, "CENTER")
      U.T(index == activeLeg and "You are here" or index == chosen and "Previewing"
        or activeLeg and index < activeLeg and "Earlier" or activeLeg and index == activeLeg + 1 and "Next" or "Later",
        cx - cell / 2, top + (own and 150 or 137), cell, "small", C.dim, "CENTER")
      U.hit(own and cx - cell / 2 + 22 or cx - 46, top + (own and 60 or 68), own and cell - 44 or 92, own and 106 or 86, area.name, "Preview this area's quests without changing your followed step.", function()
        board.leg, board.stepPage = index, 1; U.refresh()
      end, "Area " .. index .. ": " .. area.name)
    end
  end
  local row
  for _, candidate in ipairs(leg and leg.rows or {}) do
    if candidate == current then row = candidate; break end
    if not row and candidate.state == "pending" then row = candidate end
  end
  row = row or (leg and leg.rows[1])
  local finish -- closes the step's sheet once we know how tall COMING UP beside it is
  local y, left = top + height + 14, math.floor(W * 0.63)
  local bottom = y + 150
  if row then
    local preview = row ~= current
    U.T(preview and "AREA PREVIEW" or Q.autoStep() and "CURRENT STEP" or "STEP PREVIEW", 14, y + 12, left - 28, "label", C.inkSoft)
    local style = ns.questKindStyle(ns.questStepKind(row.step), row.step)
    -- the land itself, engraved in the free corner of the sheet
    local wide = left - 28
    local lands = ns.journey and ns.journey.landPlate
    if own and lands and Book.plate(U, lands(leg and leg.name or selected.zone), left - 176, y + 26, 164,
      { C.ink[1], C.ink[2], C.ink[3], 0.55 }) then wide = left - 200 end
    local titleHeight, title = U.T(excerpt(row.step.name or Q.label(row.step), 48), 14, y + 33, wide, "head", C.ink)
    title.codexLabel = Q.label(row.step)
    local textY = y + 38 + titleHeight
    local detailHeight = U.T(excerpt(Q.detail(row.step, row.requiredFor, row == current), 80), 14, textY, wide, "small", C.ink)
    local actionY = math.max(y + 114, textY + detailHeight + 10)
    bottom = math.max(bottom, actionY + 34)
    finish = function()
      U.btn(preview and "View this step" or "Continue guide", 14, bottom - 36, left - 28, function()
        if preview then openStep(row) else Q.leaveReview(); ns.showQuestViewer(); U.refresh() end
      end, true, style.label .. ": " .. Q.plain(row.step.text or ""))
      U.box(0, y, left, bottom - y, C.parch, C.edge)
    end
  else
    U.T("This route is complete.", 14, y + 18, left - 28, "head", C.ink)
    finish = function() U.box(0, y, left, bottom - y, C.parch, C.edge) end
  end
  local rx = left + (own and 22 or 14)
  if own then
    K.label(U, "COMING UP", rx, y + 12, W - rx - 12)
    lineText(leg and leg.name or areaName(selected.zone, selected), rx, y + 29, W - rx - 12, "small", C.dim)
  else
    lineText("Area: " .. (leg and leg.name or areaName(selected.zone, selected)), left + 14, y + 4, W - left - 14, "small", C.dim)
    U.T("COMING UP", left + 14, y + 25, W - left - 14, "label", C.gold)
  end
  local _, viewport = U.canvasSize()
  local limit = math.max(2, math.min(6, math.floor((viewport - 438) / 26) + 2))
  local nextY, count, seen = y + 48, 0, not row
  for _, candidate in ipairs(leg and leg.rows or {}) do
    if seen and candidate ~= row and candidate.state == "pending" and count < limit then
      local file = ns.questIcon(candidate.step)
      if file then glyph(file, rx, nextY, 16) end
      local h = U.T(excerpt(candidate.step.name or Q.label(candidate.step), 48), rx + 24, nextY + (own and 2 or 0), W - rx - 36, "small", C.light)
      nextY, count = nextY + h + 14, count + 1
    end
    if candidate == row then seen = true end
  end
  if count == 0 then
    nextY = nextY + U.T("Next area follows when this one is finished.", rx, nextY, W - left - 28, "small", C.dim)
  end
  bottom = math.max(bottom, nextY + 6)
  U.surface(left + 8, y, W - left - 8, bottom - y, C.panel, C.edgeSoft)
  finish()
  y = bottom + 12
  y = y + stepButtons(current, 0, y, W) + 12
  local state, n = dungeonState()
  local plan = ({ recommended = "Recommended", all = "All", none = "None", picks = "Your picks" })[state]
  y = y + U.T("Pace: " .. paceName() .. "  |  Dungeons: " .. plan .. (n > 0 and " (" .. n .. ")" or "") .. "  |  Elites: " .. Q.ELITE_LABELS[Q.eliteModeIndex()],
    0, y, W, "small", C.dim) + 8
  return y + actions(y, {
    { "Area steps", function() board.expanded, board.stepPage = true, 1; U.refreshTop() end, false,
      "Every step in the area you're looking at." },
    { "Step tools", function() sub = "step"; U.refreshTop() end, false, "Plan or skip runs, resume a quest, find your place.", "Step" },
    { "Explore routes", function() sub, librarySection = "guides", nil; U.refreshTop() end, false,
      "Other routes and guides for your level.", "Change route" } })
end

local DUNGEON_CARD_HEIGHT = 163
local function guideTile(section, x, y, w, dungeon)
  local status, done, total = Q.sectionStatus(section, board.suggestions)
  local kind, file, color = guideStyle(section)
  local h = dungeon and DUNGEON_CARD_HEIGHT or 158
  local own = ns.art.kit()
  U.box(x, y, w, h, C.panel, status == "current" and (own and C.gold or C.accent) or C.edgeSoft)
  local ax, mh = own and 9 or 5, own and not dungeon and 58 or 46 -- the land's picture, set into the card
  -- a dungeon's own engraving beside its name; the map's strip only where the art isn't there
  local hall = own and dungeon and Book.plate(U, guidePlate(section), x + 10, y + 11, 96,
    { C.gold[1], C.gold[2], C.gold[3], status == "outleveled" and 0.45 or 0.85 }, "border", 0)
  local tx = hall and x + 114 or x + 12
  if own and not hall then U.slice(x + ax, y + ax, w - 2 * ax, mh, "icon", { 0.82, 0.76, 0.68, 1 }, "border", 1) end
  if not hall then
  local art = U.rect(x + ax, y + ax, w - 2 * ax, mh, C.panel, nil, 0, "questTileFade")
  ns.fade(art, "HORIZONTAL", color[1], color[2], color[3], 0.22, 0.03)
  if not mapPreview(section.zone, x + ax, y + ax, w - 2 * ax, mh) then
    glyph(file, x + 14, y + 13, 28)
  end
  if dungeon then
    U.rect(x + ax, y + ax, w - 2 * ax, mh, { 0.02, 0.05, 0.08, 0.40 }, "border", -1)
    U.T("Entrance area", x + 12, y + 34, w - 24, "small", C.light)
  end
  end
  local tag = dungeon and (total > 0 and done == total and "Complete" or status == "current" and "Following" or Q.planned(section.id) and "Planned" or "Not planned") or guideTag(section, status, done, total)
  if hall then
    local quiet = tag == "Not planned" or status == "outleveled"
    local th = U.T(excerpt(section.title, 60), tx, y + 14, w - 126, "body", status == "outleveled" and C.dim or C.light)
    U.T("Levels " .. section.levels[1] .. "-" .. section.levels[2], tx, y + 17 + th, w - 126, "small", C.gold)
    badge(tag, x + w - 104, y + 72, 90, tag == "Complete" and C.green or quiet and C.dim or tag == "Following" and C.gold or color)
    U.T(done .. " of " .. total .. (total == 1 and " step done" or " steps done"), x + 12, y + 77, w - 126, "small", C.dim)
  else
  if tag then badge(tag, x + w - 104, y + 14, 90, (status == "done" or status == "outleveled") and C.dim or color) end
  U.T(excerpt(section.title, own and 72 or 48), x + 12, y + (own and (dungeon and 62 or 76) or 58), w - 24, "body", status == "outleveled" and C.dim or C.light)
  U.T("Levels " .. section.levels[1] .. "-" .. section.levels[2], x + 12, y + (dungeon and (own and 93 or 92) or own and 108 or 97), w - 24, "small", C.dim)
  end
  local barY = y + (hall and 101 or dungeon and 108 or 151)
  if own then K.bar(U, x + 12, dungeon and barY or y + 142, w - 24, done, total, status == "current" and C.gold or C.accent) else
  U.rect(x + 12, barY, w - 24, 3, TRACK)
  if total > 0 and done > 0 then U.rect(x + 12, barY, (w - 24) * done / total, 3, C.accent) end
  end
  if not dungeon and section.reward then U.T(Q.plain(section.reward), x + 12, y + (own and 124 or 120), w - 24, "small", C.dim) end
  U.hit(x, y, w, dungeon and 130 or h, section.title,
    kind .. ": " .. areaName(section.zone, section) .. ". " .. (section.reward or "Preview the guide before following it."),
    function() showGuide(section) end, section.title)
  if dungeon then
    local planned = Q.planned(section.id)
    local inLog, left = Q.runReadiness(section)
    lineText(inLog .. " in log, " .. left .. " to pick up", x + 12, y + 115, w - 24, "small", C.dim)
    U.btn("Prepare", x + 12, y + 133, w - 90, function()
      Q.setPlanned(section.id, true); Q.jump(section, nil, "prepareOnly"); ns.showQuestViewer(); U.refresh()
    end, false, "Follow outdoor pickups before entering the dungeon.").codexLabel = "Prepare: " .. section.title
    U.btn(planned and "Planned" or "Plan", x + w - 70, y + 133, 58, function()
      Q.setPlanned(section.id, not planned); ns.updateQuestSettings()
    end, planned).codexLabel = (planned and "Unplan " or "Plan ") .. section.title
  end
  return h
end

local function tileGrid(list, y, dungeon, key)
  local columns = W >= 850 and 3 or 2
  local h = dungeon and DUNGEON_CARD_HEIGHT or 158
  local _, viewport = U.canvasSize()
  local gapY = dungeon and 6 or 12
  local rows = dungeon and math.max(2, math.min(3, math.floor((viewport - y - 32) / (h + gapY)))) or 2
  local pageSize = columns * rows
  local first, ph = pager(y, #list, pageSize, key, dungeon and "dungeons" or "guides")
  y = y + ph
  local each = (W - (columns - 1) * 12) / columns
  local last = math.min(first + pageSize - 1, #list)
  for i = first, last do
    local n = i - first
    guideTile(list[i], (n % columns) * (each + 12), y + math.floor(n / columns) * (h + gapY), each, dungeon)
  end
  if #list == 0 then return y + emptyState(y, "No guides in this view yet", "Try another view, or All levels to see every guide.", "Interface\\Icons\\INV_Misc_Map_01") end
  return y + math.ceil((last - first + 1) / columns) * (h + gapY)
end

-- The raids: one wide card each with its size, bosses down and what opens it.
local function raidBoard(list, y, level)
  y = y + U.T(level >= 60 and "Raid lockouts reset once a week. Pull a boss in any order: the step window turns to the fight you start."
    or "Raids open at level 60. Read ahead: every fight has its plan and a line for tanks, healers and damage.", 0, y, W, "small", C.dim) + 10
  for _, section in ipairs(list) do
    local status = Q.sectionStatus(section, board.suggestions)
    local _, file, color = guideStyle(section)
    local done, total = Q.bossProgress(section)
    local top = y
    -- the raid's own hall, engraved across the left of its card
    local pw = 232
    local hall = Book.plate(U, guidePlate(section), 8, y + 8, pw, { C.gold[1], C.gold[2], C.gold[3], 0.85 }, "border", 0)
    local x = hall and pw + 24 or 74
    local w = W - x - 16
    if not hall then glyph(file, 16, y + 18, 44) end
    local textY = y + (hall and 20 or 14)
    textY = textY + U.T(Q.plain(section.title), x, textY, w - 104, "head", C.light) + 3
    textY = textY + U.T(sectionInfo(section) .. "  |  " .. total .. (total == 1 and " boss" or " bosses"), x, textY, w, "small", C.gold) + 5
    textY = textY + U.T(section.instanceID and "Needs the Drakefire Amulet. Entrance: " .. areaName(section.zone, section)
      or "No attunement. Entrance: " .. areaName(section.zone, section), x, textY, w, "small", C.dim) + 8
    local tag = status == "current" and "Following" or done > 0 and done == total and "Cleared" or done > 0 and done .. "/" .. total .. " down"
    if tag then badge(tag, W - 102, y + 14, 90, status == "current" and C.gold or color) end
    progressBar(x, textY, w, done, total, status == "current" and C.gold or C.accent)
    local h = math.max(hall and pw / 2 + 16 or 86, textY - top + 20)
    if hall then U.chev(W - 26, top + h - 26, 12, C.gold) end
    U.box(0, top, W, h, C.panel, status == "current" and C.gold or C.edgeSoft)
    U.hit(0, top, W, h, section.title, "Open the raid guide: preparation, every boss in order and Tier 1 hand-ins.",
      function() showGuide(section) end, section.title)
    y = top + h + 10
  end
  return y
end

local function specialGuideList(list, rows, y)
  local byGuide = {}
  for _, section in ipairs(list) do byGuide[section] = {} end
  for _, row in ipairs(rows) do
    local guide = byGuide[row.section]
    if guide then guide[#guide + 1] = row end
  end
  U.rect(0, y, W, 26, C.panel)
  U.T("GUIDE", rowWords(), y + 6, W - 292, "label", C.gold)
  U.T("LEVELS", W - 196, y + 6, 58, "label", C.gold)
  U.T("PROGRESS", W - 124, y + 6, 91, "label", C.gold)
  y = y + 28
  for i, section in ipairs(list) do
    local status, done, total = Q.sectionStatus(section, board.suggestions, byGuide[section])
    local _, file = guideStyle(section)
    local tx = rowWords()
    local h = U.T(Q.plain(section.title), tx, y + 8, W - 212 - tx, "body", C.light) + 16
    if section.reward then
      h = h + U.T(Q.plain(section.reward), tx, y + h - 4, W - 212 - tx, "small", C.dim)
    end
    h = math.max(ns.art.kit() and 40 or 36, h)
    U.rect(0, y, W, h, (status == "current" or i % 2 == 0) and C.panel or C.wash)
    U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
    if status == "current" then U.rect(0, y, 3, h, C.gold, "border", 1) end
    rowPlate(section, y, h, file)
    U.T(section.levels[1] .. "-" .. section.levels[2], W - 196, y + 10, 58, "small", C.dim)
    local finished = status == "done" or done == total and total > 0
    U.T(guideTag(section, status, done, total) or "Available", W - 124, y + 9, 91, "small",
      status == "current" and C.gold or finished and C.green or status == "suggested" and C.accent or C.dim)
    progressBar(W - 124, y + 26, 84, done, total, status == "current" and C.gold or C.accent)
    U.chev(W - 24, y + 9, 16, C.gold)
    U.hit(0, y, W, h, section.title, section.pack and Q.plain(section.pack),
      function() showGuide(section) end, section.title)
    y = y + h + 2
  end
  if #list == 0 then y = y + emptyState(y, "No guides to show", "Nothing here matches yet.", "Interface\\Icons\\INV_Misc_Key_14") end
  return y
end

-- Quests > Guides > Reputation: a row per reputation guide with your standing now and its goal.
local function repGuideList(list, rows, y)
  local byGuide = {}
  for _, section in ipairs(list) do byGuide[section] = {} end
  for _, row in ipairs(rows) do
    local guide = byGuide[row.section]
    if guide then guide[#guide + 1] = row end
  end
  U.rect(0, y, W, 26, C.panel)
  U.T("FACTION", rowWords(), y + 6, W - 288, "label", C.gold)
  U.T("YOUR STANDING", W - 236, y + 6, 140, "label", C.gold)
  U.T("GOAL", W - 84, y + 6, 60, "label", C.gold)
  y = y + 28
  for i, section in ipairs(list) do
    local status, done, total = Q.sectionStatus(section, board.suggestions, byGuide[section])
    local goal
    for _, step in ipairs(section.steps) do
      if step.type == "rep" and step.faction == section.rep then goal = step.standing end
    end
    local st = Q.standing(section.rep)
    local _, file = guideStyle(section)
    local tx = rowWords()
    local h = U.T(Q.plain(section.title), tx, y + 6, W - 252 - tx, "body", C.light) + 12
    h = h + U.T("Levels " .. section.levels[1] .. "-" .. section.levels[2] .. (section.reward and ("  -  " .. Q.plain(section.reward)) or ""),
      tx, y + h - 4, W - 252 - tx, "small", C.dim)
    h = math.max(44, h)
    U.rect(0, y, W, h, (status == "current" or i % 2 == 0) and C.panel or C.wash)
    U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
    if status == "current" then U.rect(0, y, 3, h, C.gold, "border", 1) end
    rowPlate(section, y, h, file)
    local reached = st and goal and Q.repReached(st, goal)
    if st then
      local text = st.standing == 8 and "Exalted" or (st.label .. "  " .. ns.thousands(st.value) .. " / " .. ns.thousands(st.size))
      U.T(text, W - 236, y + 8, 140, "small", reached and C.green or C.light)
      progressBar(W - 236, y + 26, 130, st.standing == 8 and 1 or st.value, st.standing == 8 and 1 or st.size,
        reached and C.green or C.accent)
    else
      U.T("Not met yet", W - 236, y + 8, 140, "small", C.dim)
    end
    U.T(goal and Q.STANDINGS[goal] or "-", W - 84, y + 8, 60, "small", reached and C.green or C.gold)
    U.chev(W - 24, y + 9, 16, C.gold)
    local tip = st and ("You are " .. st.label .. " with " .. st.name .. ".") or "The game hasn't shown this faction to you yet."
    U.hit(0, y, W, h, section.title, tip .. "\n" .. done .. " of " .. total .. " steps done.",
      function() showGuide(section) end, section.title)
    y = y + h + 2
  end
  if #list == 0 then y = y + emptyState(y, "No reputation guides", "Nothing here matches yet.", "Interface\\Icons\\INV_Scroll_05") end
  return y
end

-- Quests > Guides > Holidays: a row per holiday guide, the events on today first, then in the
-- year's order. The tag says whether the game's calendar has the event on today.
local function holidayState(section)
  local on = Q.holidayOn(section)
  if on then return "On now", C.green end
  if on == false then return "Not on today", C.dim end
  return "See the calendar", C.dim
end
local function holidayGuideList(list, rows, y)
  local byGuide, rank = {}, {}
  for i, key in ipairs(Q.HOLIDAY_ORDER) do rank[key] = i end
  for _, section in ipairs(list) do byGuide[section] = {} end
  for _, row in ipairs(rows) do
    local guide = byGuide[row.section]
    if guide then guide[#guide + 1] = row end
  end
  local sorted = {}
  for i, section in ipairs(list) do sorted[i] = { section = section, i = i, on = Q.holidayOn(section) and 0 or 1 } end
  table.sort(sorted, function(a, b)
    if a.on ~= b.on then return a.on < b.on end
    local ra, rb = rank[a.section.holiday] or 99, rank[b.section.holiday] or 99
    if ra ~= rb then return ra < rb end
    return a.i < b.i
  end)
  U.rect(0, y, W, 26, C.panel)
  U.T("HOLIDAY", rowWords(), y + 6, W - 288, "label", C.gold)
  U.T("TODAY", W - 236, y + 6, 110, "label", C.gold)
  U.T("PROGRESS", W - 124, y + 6, 91, "label", C.gold)
  y = y + 28
  for i, entry in ipairs(sorted) do
    local section = entry.section
    local status, done, total = Q.sectionStatus(section, board.suggestions, byGuide[section])
    local _, file = guideStyle(section)
    local tx = rowWords()
    local h = U.T(Q.plain(section.title), tx, y + 6, W - 252 - tx, "body", C.light) + 12
    h = h + U.T("Levels " .. section.levels[1] .. "-" .. section.levels[2] .. (section.reward and ("  -  " .. Q.plain(section.reward)) or ""),
      tx, y + h - 4, W - 252 - tx, "small", C.dim)
    h = math.max(44, h)
    U.rect(0, y, W, h, (status == "current" or i % 2 == 0) and C.panel or C.wash)
    U.rect(0, y + h - 1, W, 1, C.edgeSoft, "border")
    if status == "current" then U.rect(0, y, 3, h, C.gold, "border", 1) end
    rowPlate(section, y, h, file)
    local state, colour = holidayState(section)
    U.T(state, W - 236, y + 10, 110, "small", colour)
    local finished = total > 0 and done == total
    U.T(guideTag(section, status, done, total) or "Available", W - 124, y + 9, 91, "small",
      status == "current" and C.gold or finished and C.green or C.dim)
    progressBar(W - 124, y + 26, 84, done, total, status == "current" and C.gold or C.accent)
    U.chev(W - 24, y + 9, 16, C.gold)
    local event = Q.HOLIDAY_NAMES[section.holiday] or "the event"
    local tip = state == "On now" and ("The game's calendar has " .. event .. " on today.")
      or state == "Not on today" and ("Its quests are only offered while " .. event .. " is on.")
      or ("Check the game's calendar for " .. event .. ".")
    U.hit(0, y, W, h, section.title, tip .. "\n" .. done .. " of " .. total .. " steps done.",
      function() showGuide(section) end, section.title)
    y = y + h + 2
  end
  if #list == 0 then y = y + emptyState(y, "No holiday guides", "Nothing here matches yet.", "Interface\\Icons\\INV_Misc_Gift_01") end
  return y
end

-- Quests > Packs: guide packs from other addons. The overview has a card per pack (a pack
-- registered in parts under one title is one card), the pack you're following first; a pack's page
-- puts the guides for your level first, then its guides folded by group (the pack's `group`, else
-- the level band). Refused packs list why.
local BAD = { 1, 0.45, 0.4 }
local PACK_ICON = "Interface\\Icons\\INV_Misc_Book_09"

local function packEntries(sections)
  local have, list, byTitle, others = {}, {}, {}, 0
  for _, section in ipairs(sections) do if section.packID then have[section] = true end end
  for _, pack in ipairs(ns.guidePacks.packs()) do
    local key = Q.plain(pack.title):lower()
    local entry = byTitle[key]
    if not entry then
      entry = { key = key, title = Q.plain(pack.title), guides = {} }
      byTitle[key] = entry
      list[#list + 1] = entry
    end
    for _, field in ipairs({ "author", "version", "notes", "website" }) do
      entry[field] = entry[field] or pack[field]
    end
    for _, section in ipairs(pack.guides) do
      if have[section] then entry.guides[#entry.guides + 1] = section end
    end
  end
  local shown = {}
  for _, entry in ipairs(list) do
    if #entry.guides > 0 then shown[#shown + 1] = entry else others = others + 1 end
  end
  return shown, others
end

-- rows grouped by guide, so a page of 60 guides reads each guide's progress once
local function rowsByGuide(rows)
  local by = {}
  for _, row in ipairs(rows) do
    local list = by[row.section]
    if not list then list = {}; by[row.section] = list end
    list[#list + 1] = row
  end
  return by
end

-- A pack's figures: guides, done, the one you follow, and the best pick for your level (the
-- current guide, else the highest-starting unfinished guide whose levels hold yours).
local function packFacts(entry, by, level)
  local facts = { done = 0, total = #entry.guides, status = {} }
  for _, section in ipairs(entry.guides) do
    local status, done, total = Q.sectionStatus(section, board.suggestions, by[section] or {})
    local finished = status == "done" or (total > 0 and done == total)
    facts.status[section] = { status, done, total, finished }
    if finished then facts.done = facts.done + 1 end
    if status == "current" then facts.current = section end
    if not finished and status ~= "outleveled" and level >= section.levels[1] and level <= section.levels[2] then
      facts.forLevel = facts.forLevel or {}
      facts.forLevel[#facts.forLevel + 1] = section
    end
  end
  if facts.forLevel then
    table.sort(facts.forLevel, function(a, b)
      if a.levels[1] ~= b.levels[1] then return a.levels[1] > b.levels[1] end
      return a.levels[2] < b.levels[2]
    end)
  end
  facts.pick = facts.current or (facts.forLevel and facts.forLevel[1])
  return facts
end

local function packCard(entry, facts, x, y, w)
  local h = 118
  U.box(x, y, w, h, C.panel, facts.current and C.accent or C.edgeSoft)
  glyph(PACK_ICON, x + 14, y + 14, 28)
  U.chev(x + w - 24, y + 16, 12, C.gold)
  if facts.current then badge("Following", x + w - 134, y + 13, 100) end
  lineText(entry.title, x + 52, y + 18, w - (facts.current and 196 or 90), "body", C.light)
  local about = facts.total .. (facts.total == 1 and " guide" or " guides") .. "  -  " .. facts.done .. " done"
  if entry.author then about = "by " .. entry.author .. "  -  " .. about end
  lineText(about, x + 14, y + 52, w - 28, "small", C.dim)
  U.rect(x + 14, y + 72, w - 28, 3, TRACK)
  if facts.done > 0 then U.rect(x + 14, y + 72, (w - 28) * facts.done / facts.total, 3, C.accent) end
  local pick = facts.pick
  lineText(pick and ((pick == facts.current and "Following: " or "For your level: ") .. Q.plain(pick.title))
    or "Nothing for your level right now", x + 14, y + 88, w - 28, "small", pick and C.gold or C.dim)
  U.hit(x, y, w, h, entry.title, entry.notes and Q.plain(entry.notes) or "Open this pack's guides.", function()
    board.pack, board.packOpen = entry.key, nil; U.refreshTop()
  end, "Pack " .. entry.title)
  return h
end

local function packOverview(entries, others, by, level, y)
  y = y + U.T("Guides from other addons. Open a pack, pick a guide and start it from its page; Codex's own route waits"
    .. " until the guide ends.", 0, y, W, "small", C.dim) + 12
  local facts = {}
  for _, entry in ipairs(entries) do facts[entry] = packFacts(entry, by, level) end
  table.sort(entries, function(a, b)
    if (facts[a].current ~= nil) ~= (facts[b].current ~= nil) then return facts[a].current ~= nil end
    if (facts[a].pick ~= nil) ~= (facts[b].pick ~= nil) then return facts[a].pick ~= nil end
    return a.title < b.title
  end)
  local each = (W - 12) / 2
  for i, entry in ipairs(entries) do
    packCard(entry, facts[entry], ((i - 1) % 2) * (each + 12), y + math.floor((i - 1) / 2) * 130, each)
  end
  y = y + math.ceil(#entries / 2) * 130
  if #entries == 0 then y = y + U.T("None of your packs has a guide for this character.", 0, y, W, "body", C.dim) + 12 end
  if others > 0 then
    y = y + U.T(others .. (others == 1 and " more pack is" or " more packs are") .. " for other characters (faction, race or class).",
      0, y, W, "small", C.dim) + 12
  end
  for _, bad in ipairs(ns.guidePacks.rejected()) do
    local top = y
    y = y + 12
    glyph("Interface\\Icons\\INV_Misc_QuestionMark", 14, y, 20)
    lineText(Q.plain(bad.title) .. ": not loaded", 44, y + 2, W - 58, "body", BAD)
    y = y + 30
    y = y + U.T("The pack's author can fix these:", 14, y, W - 28, "small", C.dim) + 4
    for i = 1, math.min(6, #bad.errors) do
      y = y + U.T("- " .. Q.plain(bad.errors[i]), 22, y, W - 36, "small", C.light) + 4
    end
    y = y + U.T("Type /codex packs to list every problem in chat.", 14, y + 2, W - 28, "small", C.dim) + 14
    U.box(0, top, W, y - top, C.panel, BAD)
    y = y + 12
  end
  return y
end

local function bandOf(section)
  for _, band in ipairs(BANDS) do
    if section.levels[1] >= band[1] and section.levels[1] <= band[2] then return band[3] end
  end
  return "OTHER GUIDES"
end

local function packPage(entry, rows, by, level, y)
  local facts = packFacts(entry, by, level)
  local about = {}
  if entry.author then about[#about + 1] = "by " .. Q.plain(entry.author) end
  if entry.version then about[#about + 1] = "version " .. Q.plain(entry.version) end
  about[#about + 1] = facts.total .. (facts.total == 1 and " guide" or " guides") .. " for this character, " .. facts.done .. " done"
  y = y + U.T(table.concat(about, "  -  "), 0, y, W, "small", C.dim) + 6
  if entry.notes then y = y + U.T(Q.plain(entry.notes), 0, y, W, "body", C.light) + 6 end
  if entry.website then y = y + U.T(Q.plain(entry.website), 0, y, W, "small", C.dim) + 6 end
  y = y + 8
  if facts.forLevel or facts.current then
    local top = {}
    if facts.current then top[1] = facts.current end
    for _, section in ipairs(facts.forLevel or {}) do
      if section ~= facts.current and #top < 4 then top[#top + 1] = section end
    end
    y = y + U.sectionTitle("FOR YOUR LEVEL", y)
    y = specialGuideList(top, rows, y) + 16
  end
  -- groups: the pack's own, else level bands; the one holding your pick starts open
  local groups, order = {}, {}
  local named = false
  for _, section in ipairs(entry.guides) do if section.group then named = true end end
  for _, section in ipairs(entry.guides) do
    local key = named and Q.plain(section.group or "Other guides"):upper() or bandOf(section)
    if not groups[key] then groups[key] = {}; order[#order + 1] = key end
    groups[key][#groups[key] + 1] = section
  end
  if not named then
    table.sort(order, function(a, b) return groups[a][1].levels[1] < groups[b][1].levels[1] end)
  end
  board.packOpen = board.packOpen or {}
  local pick = facts.pick
  y = y + U.sectionTitle("ALL GUIDES", y)
  for _, key in ipairs(order) do
    local list, finished = groups[key], 0
    local holdsPick = false
    for _, section in ipairs(list) do
      if facts.status[section][4] then finished = finished + 1 end
      if section == pick then holdsPick = true end
    end
    local open = board.packOpen[key]
    if open == nil then open = #order == 1 or holdsPick or (not pick and #entry.guides <= 12) end
    U.rect(0, y, W, 28, C.wash)
    U.fold(open, 8, y + 6)
    local label = (open and "- " or "+ ") .. key .. ": " .. #list .. (#list == 1 and " guide" or " guides")
      .. (finished > 0 and ", " .. finished .. " done" or "")
    lineText(key, 32, y + 7, W - 200, "label", C.gold)
    U.T(#list .. (#list == 1 and " guide" or " guides") .. (finished > 0 and ", " .. finished .. " done" or ""),
      W - 170, y + 8, 160, "small", C.dim, "RIGHT")
    U.hit(0, y, W, 28, key, open and "Fold this group." or "Show this group's guides.", function()
      board.packOpen[key] = not open; U.refresh()
    end, label)
    y = y + 32
    if open then y = specialGuideList(list, rows, y) + 10 end
  end
  return y
end

local function bossPage(section, bosses, current, y)
  local done, total = Q.bossProgress(section)
  y = y + U.sectionTitle("BOSSES IN ORDER  -  " .. done .. "/" .. total .. " bosses"
    .. (#bosses > total and "  +  " .. #bosses - total .. " optional" or ""), y)
  y = y + 4
  local active
  for i, row in ipairs(bosses) do if row == current then active = i; break end end
  local i = board.bossPreview or active or (total > 0 and done == total and #bosses or 1)
  local row = bosses[i]
  -- the run as a line of numbered seals between the two arrows: green once down, vellum for the one you read
  local side = 124
  if i > 1 then
    U.btn("< Previous boss", 0, y, side, function() board.bossPreview = i - 1; U.refreshTop() end).codexLabel = "Previous boss"
  end
  if i < #bosses then
    U.btn("Next boss >", W - side, y, side, function() board.bossPreview = i + 1; U.refreshTop() end).codexLabel = "Next boss"
  end
  local each = math.min(38, (W - 2 * side - 24) / #bosses)
  local bx = (W - each * #bosses) / 2
  for n, boss in ipairs(bosses) do
    local x, down = bx + (n - 1) * each, boss.state == "done"
    local lit = n == i
    if lit and ns.art.kit() then K.slip(U, x + 2, y, each - 4, 24)
    else U.box(x + 2, y, each - 4, 24, lit and C.btnOn or C.wash, n == active and C.gold or C.edgeSoft) end
    U.T(tostring(n), x + 2, y + 6, each - 4, "small",
      lit and (ns.art.kit() and C.slipInk or C.btnOnInk) or down and C.green or n == active and C.gold or C.light, "CENTER")
    U.hit(x + 2, y, each - 4, 24, Q.plain(boss.step.name), down and "Defeated." or n == active and "The fight you are on." or "Read this fight.",
      function() board.bossPreview = n; U.refreshTop() end, "Boss " .. n)
  end
  if board.bossPreview and active and active ~= i then
    U.btn("Current boss", (W - 130) / 2, y + 30, 130, function() board.bossPreview = nil; U.refreshTop() end)
    y = y + 30
  end
  local top = y + 34
  y = top + 14
  local status = row.state == "done" and "Defeated" or row.state == "skipped" and "Skipped" or i == active and "Current"
  if status then badge(status, W - 104, y, 90, row.state == "done" and C.green or C.gold) end
  y = y + U.T("BOSS " .. i .. (row.step.optionalBoss and "  -  OPTIONAL" or " OF " .. #bosses), 16, y, W - 134, "label", C.gold) + 4
  y = y + U.T(Q.plain(row.step.name), 16, y, W - 134, "head", C.light) + 8
  local name = 132 -- the column the names stand in, their advice beside them
  for _, block in ipairs(Q.detailBlocks(row.step)) do
    if block.kind == "tactic" then
      U.rect(16, y - 1, W - 32, 1, C.edgeSoft, "border")
      local mine = Q.plain(block.name):find("%(you%)$")
      local h = math.max((U.T(Q.plain(block.name), 16, y + 5, name - 8, "small", C.gold)),
        (U.T(Q.plain(block.text), 16 + name, y + 4, W - 32 - name, "body", C.light)))
      if mine then U.rect(8, y + 2, 3, h + 6, C.gold, "border", 1) end
      y = y + h + 11
    elseif block.kind == "heading" then
      y = y + 6
      y = y + K.label(U, Q.plain(block.text):upper(), 16, y, W - 32) + 4
    else
      y = y + U.T(Q.plain(block.text), 16, y, W - 32, block.kind == "text" and "body" or "small", block.tone == "warn" and C.gold or block.tone == "head" and C.dim or C.light) + 6
    end
  end
  y = y + 6
  -- share this fight: the group's chat, or one player
  local half = (W - 32) / 2
  U.btn("Post tactics", 12, y, half, function() ns.postBossTactics(row.step) end, false,
    "Sends this boss's plan and mechanics to your party chat, a line each. On your own, they show only in your chat window.")
  U.btn("Whisper tactics", 20 + half, y, half, function() ns.askBossWhisper(row.step) end, false,
    "Sends them to one player only, so the party chat stays quiet.")
  y = y + 32
  if i == active then
    local skip = Q.bossSkipLabel(row.step)
    local width = (W - 32) / 2
    if skip then
      U.btn(skip, 12, y, width, function() Q.leaveReview(); ns.moveQuestStep(false, true) end, true)
    end
    U.btn("Mark defeated", skip and 20 + width or 12, y, width, function() Q.leaveReview(); ns.moveQuestStep(false) end)
    y = y + 28
  elseif Q.guideEnabled() and row.state == "pending" then
    U.btn("Follow from this boss", 12, y, W - 24, function()
      board.bossPreview = nil
      Q.jump(section, nil, "inside", row)
      ns.showQuestViewer()
    end)
    y = y + 28
  end
  U.box(0, top, W, y - top + 8, C.panel, i == active and C.accent or C.edgeSoft)
  return y + 20
end

local function guidePage(rows, section)
  local enabled = Q.guideEnabled()
  local back = pageFrom or (not enabled and "route")
  local backLabel = (back == "prep" or back == "prepTab") and "Back to 60 Prep" or back == "route" and "Back to the route"
    or back == "packs" and "Back to packs" or "Back to guides"
  local function goBack()
    librarySection, pageFrom = nil, nil
    if back == "prepTab" then ns.openTab("prep", true); return end
    if back then sub = back end
    U.refreshTop()
    if (not back or back == "packs") and board.libraryScroll then U.scrollTo(board.libraryScroll) end
    board.libraryScroll = nil
  end
  local special = section.category == "special"
  -- a special guide's long step list keeps its way back pinned above the scrolling rows
  if special then U.pinListAction(backLabel, goBack) end
  local status, done, total = Q.sectionStatus(section)
  local onIt, dungeon = enabled and status == "current", section.category == "dungeon"
  local current = enabled and Q.routeRow()
  local preview = not onIt
  local kind = guideStyle(section)
  local y = header((preview and "PREVIEW: " or "FOLLOWING THIS GUIDE: ") .. kind:upper(), section.title,
    not special and backLabel or nil, goBack, total > 0 and done == total and "Complete" or onIt and "Following" or "Preview")
  -- What this guide is, on one card with its engraving at the right.
  local top, pw = y, W >= 520 and 232 or 0
  local hall = pw > 0 and Book.plate(U, guidePlate(section), W - pw - 8, y + 8, pw, { C.gold[1], C.gold[2], C.gold[3], 0.8 }, "border", 0)
  local tw = hall and W - pw - 44 or W - 32
  y = y + 14
  local function line(text, kind, color, gap) y = y + U.T(text, 16, y, tw, kind or "small", color or C.dim) + (gap or 6) end
  line("Area: " .. areaName(section.zone, section) .. "  |  " .. sectionInfo(section), "small", C.light, 8)
  if section.pack then
    line("Guide pack: " .. Q.plain(section.pack))
    if section.summary then line(Q.plain(section.summary), "body", C.light) end
    local after = Q.nextGuide and Q.nextGuide(section)
    if after then line("Next guide: " .. Q.plain(after.title) .. " (it starts by itself)") end
  end
  if section.reward then line("You get: " .. Q.plain(section.reward), "small", C.gold) end
  if section.holiday then
    local on, event = Q.holidayOn(section), Q.HOLIDAY_NAMES[section.holiday] or "the event"
    line(on and ("On now: the game's calendar has " .. event .. " on today.")
      or on == false and ("Not on today: its quests are only offered while " .. event .. " is on.")
      or ("Check the game's calendar: its quests are only offered while " .. event .. " is on."),
      "small", on and C.green or C.dim)
  end
  local minimum = Q.guideMinimum(section)
  local live = not minimum and enabled and Q.guidanceMode() ~= "prep"
  local leveling, finished = not section.category, total > 0 and done == total
  if minimum then line("Available at level " .. minimum, "body")
  elseif Q.guidanceMode() == "prep" then line("Start live guidance from Max Level Prep.", "body")
  elseif not enabled then line("The Codex quest guide is off. You can browse its steps here.", "body")
  elseif dungeon then
    if not section.raid then line(runInfo(section)) end
  elseif leveling then
    if onIt then line(section.side and "You are following this guide." or "You are on this route.", "small", C.gold)
    elseif not section.side and finished then line("Completed: all " .. total .. " steps of this route are done (100%).", "body", C.green)
    elseif done > 0 and not finished then line(done .. " of " .. total .. " steps done (" .. math.floor(done * 100 / total) .. "%).", "small", C.gold) end
    local _, _, _, level, selected = Q.rows()
    if not onIt and selected and not finished then line("You are on " .. Q.plain(selected.title) .. " until you start this one.") end
    if status == "later" then line("It starts at level " .. section.levels[1] .. "; you are " .. level .. ".", "small", C.gold) end
  end
  -- a taste of its quests where the card has room
  local names, seen = {}, {}
  for _, row in ipairs(total > 0 and not section.raid and not section.summary and Q.sectionRows(section) or {}) do
    local title = row.step.type == "accept" and row.state ~= "filtered" and row.step.name
    if title and not seen[title] then seen[title] = true; names[#names + 1] = Q.plain(title) end
  end
  if #names > 0 and y < top + 66 then
    local shown = {}
    for i = 1, math.min(#names, 5) do shown[i] = names[i] end
    line("Quests: " .. table.concat(shown, ", ") .. (#names > 5 and " and " .. #names - 5 .. " more." or "."))
  end
  y = math.max(y + 24, top + (hall and pw / 2 + 16 or 0))
  if total > 0 then
    -- the bar runs along the card's foot, under the words
    U.T(math.floor(done * 100 / total + 0.5) .. "%", 16 + tw - 40, y - 22, 40, "small", done > 0 and C.gold or C.dim, "RIGHT")
    K.bar(U, 16, y - 20, tw - 50, 7, done / total, finished and C.green or C.accent)
  end
  U.box(0, top, W, y - top, C.panel, onIt and C.gold or C.edgeSoft)
  y = y + 10
  -- What you can do with it.
  if live then
    if dungeon then
      y = y + actions(y, {
        { "Follow this guide", function() followGuide(section) end, not onIt },
        { "Start inside", function() followGuide(section, "inside") end },
        { "After the run", function() followGuide(section, "after") end },
      })
      if not section.raid then -- raids have no outdoor pickups to plan
        local planned = Q.planned(section.id)
        y = y + actions(y, {
          { planned and "Planned (in your route)" or "Plan this run", function()
            Q.setPlanned(section.id, not planned); ns.updateQuestSettings()
          end, planned, planned and "Its pickups are in your route. Click to take them out." or "Puts its quest pickups in your leveling route.",
            planned and "Planned: its pickups are in your route" or "Plan this run" },
          { "Prepare quests", function() Q.setPlanned(section.id, true); followGuide(section, "prepareOnly") end, false,
            "Follow only its pickups for now." },
        })
      end
    elseif leveling and onIt then
      y = y + actions(y, { { "First open step", function() startGuide(section) end }, { "See your step", function() show("step") end } })
    elseif leveling then
      if section.side or not finished then
        y = y + actions(y, { { section.side and "Start this guide" or "Start this route", function() startGuide(section) end, true } })
      end
    elseif special and onIt then
      y = y + actions(y, { { "See current step", function() Q.leaveReview(); ns.showQuestViewer() end } })
    else
      y = y + actions(y, { { "Follow this guide", function() followGuide(section) end, true } })
    end
    y = y + 4
  end
  -- Guides that belong with this one, two to a row.
  local also = {}
  for _, id in ipairs(section.links or {}) do
    local linked = Q.section(id)
    if linked then also[#also + 1] = { linked.title, function() showGuide(linked) end, false, "Opens that guide's page." } end
  end
  if #also > 0 then
    local x, across = 104, 3
    local each = (W - x - (across - 1) * 8) / across
    for i, entry in ipairs(also) do
      local col = (i - 1) % across
      if i == 1 then K.label(U, "ALSO READ", 0, y + 6, x) elseif col == 0 then y = y + 30 end
      U.btn(entry[1], x + col * (each + 8), y, each, entry[2], false, entry[4])
    end
    y = y + 34
  end
  local list = rows
  if section.category == "special" then return specialSteps(list, section, y, true) end
  if dungeon then
    local phases, labels = { "prepare", "inside", "after" }, { "Prepare", "Inside", "Turn-ins" }
    local phase = board.phase or (onIt and current and current.section == section and current.step.phase) or "prepare"
    local lit = 1
    for i, value in ipairs(phases) do
      if value == phase then lit = i end
      if onIt and current and current.section == section and (current.step.phase or "prepare") == value then labels[i] = labels[i] .. " (now)" end
    end
    y = y + U.segments(0, y, W, labels, lit, function(i)
      board.phase, board.leg, board.stepPage, board.bosses, board.bossPreview = phases[i], nil, 1, nil, nil
      U.refreshTop()
    end) + 10
    local bosses = Q.bossRows(section)
    if bosses then
      local showing = board.bosses == true or (board.bosses == nil and phase == "inside")
      -- beside the page's heading, so the list starts a row higher
      U.btn(showing and "Quest checklist" or "Bosses in order", W - 150, y - 2, 150, function()
        board.bosses, board.bossPreview = not showing, nil
        U.refreshTop()
      end)
      if showing then return bossPage(section, bosses, current, y) end
    end
    list = {}
    for _, row in ipairs(rows) do
      if row.section == section and row.step.type ~= "boss" and (row.step.phase or "prepare") == phases[lit] then
        list[#list + 1] = row
      end
    end
    U.T(({ prepare = "BEFORE YOU GO", inside = "INSIDE", after = "AFTER THE RUN" })[phases[lit]], 0, y + 4, W - 160, "label", C.gold)
    y = y + 30
  end
  return areaCards(list, section, y, true)
end

local function routeBoard(rows, sections, level, dungeon)
  if librarySection then return guidePage(rows, librarySection) end
  local raiding = dungeon and #Q.dungeons(true) > 0 and (board.groupView or (level >= 60 and "raids" or "dungeons")) == "raids"
  local y = header(raiding and "YOUR RAID BOARD" or dungeon and "YOUR DUNGEON BOARD" or "CHOOSE YOUR ADVENTURE",
    raiding and "Gather your raid" or dungeon and "Prepare. Group up. Go." or guideView == "special" and "Special guides"
    or guideView == "rep" and "Reputation guides" or guideView == "holiday" and "Holiday guides"
    or guideView == "all" and "Routes by level" or guideView == "class" and "Class quests" or "Routes for your level")
  if dungeon then
    local raids = Q.dungeons(true)
    if #raids > 0 then
      -- Beside the title, so the grid keeps its rows. Raids come first once you're 60.
      local view = board.groupView or (level >= 60 and "raids" or "dungeons")
      U.segments(W - 280, 6, 280, { "All dungeons", "Raids" }, view == "raids" and 2 or 1, function(i)
        board.groupView, board.dungeonPage = i == 2 and "raids" or "dungeons", 1; U.refreshTop()
      end, { "Every dungeon guide and your dungeon plan.", "Onyxia's Lair, the Barrow Deeps and Hyjal Summit, boss by boss." })
      if view == "raids" then return raidBoard(raids, y, level) end
    end
    y = y + dungeonChoices(0, y, W) + 12
    return tileGrid(Q.dungeons(), y, true, "dungeonPage")
  end
  if guideView == "special" or guideView == "rep" or guideView == "holiday" then U.pinListAction("Back to top", function() U.scrollTo(0) end) end
  local labels, views = { "Your level", "All levels", "Special", "Reputation", "Holidays", "Class" }, { "level", "all", "special", "rep", "holiday", "class" }
  local lit = 1
  for i, view in ipairs(views) do if guideView == view then lit = i end end
  y = y + U.segments(0, y, W, labels, lit, function(i)
    guideView, board.routePage, query, draft = views[i], 1, "", ""; U.refreshTop()
  end) + 10
  local function search() query, board.routePage = draft, 1; U.refreshTop() end
  U.questSearch(8, y, W - 100, draft, function(value) draft = value end, search)
  U.btn("Search", W - 80, y, 80, search)
  y = y + 34
  local groups = { leveling = {}, special = {}, rep = {}, holiday = {}, class = {}, dungeon = {}, packs = {} }
  for _, section in ipairs(sections) do
    local key = section.packID and "packs" or section.rep and "rep" or section.holiday and "holiday" or section.category or (section.side and "class" or "leveling")
    if groups[key] and not section.prepAlias then groups[key][#groups[key] + 1] = section end
  end
  if query:find("%S") then
    local found, matches = Q.find(query)
    if guideView == "special" or guideView == "rep" or guideView == "holiday" then
      local rep, holiday = guideView == "rep", guideView == "holiday"
      local function wanted(section)
        return section.category == "special" and not section.packID and (not section.rep) == not rep
          and (not section.holiday) == not holiday
      end
      local list = {}
      for _, section in ipairs(found) do
        if wanted(section) then list[#list + 1] = section end
      end
      U.btn("Clear search", 0, y, 120, function() query, draft = "", ""; U.refreshTop() end)
      y = (rep and repGuideList or holiday and holidayGuideList or specialGuideList)(list, rows, y + 34)
      local heading
      for _, row in ipairs(matches) do
        if wanted(row.section) and row.state ~= "filtered" then
          if not heading then y = y + U.sectionTitle("Matching steps", y); heading = true end
          local title = Q.plain(row.step.name or Q.label(row.step))
          local h = U.T(title, 32, y + 6, W - 44, "body", C.light) + 12
          h = h + U.T(Q.plain(row.section.title), 32, y + h - 4, W - 44, "small", C.dim)
          U.rect(0, y, W, h, C.wash)
          local file = ns.questIcon(row.step)
          if file then glyph(file, 8, y + 6, 16) end
          U.hit(0, y, W, h, title, row.section.title .. "\n" .. Q.detail(row.step),
            function() showGuide(row.section, row) end, title)
          y = y + h + 3
        end
      end
      return y
    end
    local list, filtered = {}, 0
    for _, section in ipairs(found) do list[#list + 1] = { section = section } end
    for _, row in ipairs(matches) do
      if row.state == "filtered" then filtered = filtered + 1
      else list[#list + 1] = { row = row } end
    end
    U.btn("Clear search", 0, y, 120, function() query, draft, board.routePage = "", "", 1; U.refreshTop() end)
    y = y + 34
    local first, ph = pager(y, #list, 4, "routePage", "guides")
    y = y + ph
    local each = (W - 12) / 2
    for i = first, math.min(first + 3, #list) do
      local item, n = list[i], i - first
      local x, top = (n % 2) * (each + 12), y + math.floor(n / 2) * 170
      if item.section then guideTile(item.section, x, top, each, false)
      else
        local row = item.row
        U.box(x, top, each, 132, C.panel, C.edgeSoft)
        glyph(ns.questIcon(row.step) or "Interface\\Icons\\INV_Misc_Note_01", x + 12, top + 12, 24)
        local _, title = U.T(excerpt(row.step.name or Q.label(row.step), 60), x + 12, top + 49, each - 24, "body", C.light)
        title.codexLabel = Q.label(row.step)
        lineText(row.section.title, x + 12, top + 103, each - 24, "small", C.dim)
        U.hit(x, top, each, 132, Q.label(row.step), Q.detail(row.step), function() showGuide(row.section, row) end, Q.label(row.step))
      end
    end
    if #list == 0 then
      U.T(filtered > 0 and "Matching quests are outside your current route options. Review Options > Your route to change optional quest choices."
        or "No matching guides or quests.", 0, y, W, "body", C.dim)
    end
    return y + math.max(1, math.ceil(math.min(4, #list) / 2)) * 170
  end
  if guideView == "all" then
    local band = board.band
    if not band then
      local cards = {}
      for i, value in ipairs(BANDS) do
        local n, finished = 0, 0
        for _, section in ipairs(groups.leveling) do
          if section.levels[1] >= value[1] and section.levels[1] <= value[2] then
            n = n + 1
            if Q.sectionStatus(section) == "done" then finished = finished + 1 end
          end
        end
        cards[i] = { i, "Levels " .. value[1] .. "-" .. value[2],
          (i == 1 and "Starting zones: " or "") .. n .. (n == 1 and " route" or " routes") .. (finished > 0 and ", " .. finished .. " done" or ""),
          "Interface\\Icons\\INV_Misc_Map_01", nil, nil, value[3] }
      end
      return y + menuCards(cards, y, function(i) board.band, board.routePage = BANDS[i], 1; U.refreshTop() end, 84)
    end
    U.btn("All level bands", W - BACK_W, y, BACK_W, function() board.band = nil; U.refreshTop() end)
    U.T("Levels " .. band[1] .. "-" .. band[2], 0, y + 3, W - BACK_W - 12, "head", C.light)
    local list = {}
    for _, section in ipairs(groups.leveling) do if section.levels[1] >= band[1] and section.levels[1] <= band[2] then list[#list + 1] = section end end
    return tileGrid(list, y + 34, false, "routePage")
  end
  local list = {}
  if guideView == "special" then return specialGuideList(groups.special, rows, y)
  elseif guideView == "rep" then return repGuideList(groups.rep, rows, y)
  elseif guideView == "holiday" then return holidayGuideList(groups.holiday, rows, y)
  elseif guideView == "class" then list = groups.class
  else
    local suggested = {}
    for _, section in ipairs(Q.suggestions(true)) do suggested[section] = true end
    for _, section in ipairs(groups.leveling) do
      local status = Q.sectionStatus(section, suggested)
      if status == "current" or suggested[section] or (level >= section.levels[1] - 1 and level <= section.levels[2]) then list[#list + 1] = section end
    end
    table.sort(list, function(a, b)
      local ac, bc = Q.sectionStatus(a) == "current", Q.sectionStatus(b) == "current"
      if ac ~= bc then return ac end
      return a.levels[1] < b.levels[1]
    end)
  end
  return tileGrid(list, y, false, "routePage")
end

local function packsBoard(rows, sections, level)
  if librarySection then return guidePage(rows, librarySection) end
  local entries, others = packEntries(sections)
  local by = rowsByGuide(rows)
  local entry
  for _, candidate in ipairs(entries) do if candidate.key == board.pack then entry = candidate end end
  board.pack = entry and entry.key or nil
  if entry then
    U.pinListAction("Back to top", function() U.scrollTo(0) end)
    local y = header("GUIDE PACK", entry.title, "All packs", function() board.pack = nil; U.refreshTop() end)
    return packPage(entry, rows, by, level, y)
  end
  return packOverview(entries, others, by, level, header("GUIDES FROM OTHER ADDONS", "Guide packs"))
end

local BADGE_INK = { 0.05, 0.05, 0.05, 1 }
local function navigation(selected, counts)
  counts = counts or {}
  local _, viewport = U.canvasSize()
  local height = ns.windowFitsPage() and 470 or math.max(470, viewport)
  local gold = C.gold
  local own = ns.art.kit()
  if own then
    U.slice(0, 0, 95, height, "card", nil, nil, L_PANEL)
  elseif bookOn() then
    -- the rail is the book's spine: a darker strip of the leather, tooled in gold
    U.rect(0, 0, 94, height, { 0, 0, 0, 0.38 }, nil, L_PANEL)
    Book.frame(U, 3, 3, 88, height - 6, { gold[1], gold[2], gold[3], 0.3 }, -6)
    Book.frame(U, 6, 6, 82, height - 12, { gold[1], gold[2], gold[3], 0.12 }, -6)
    U.rect(94, 0, 1, height, { 0, 0, 0, 0.8 }, "border")
  else
    U.rect(0, 0, 94, height, C.panel)
    U.rect(94, 0, 1, height, C.edgeSoft, "border")
  end
  U.T("QUESTS", 8, 10, 78, "label", C.gold, "CENTER")
  if own then
    Book.piece(U, "gem", 42, 24, 10, 10, { gold[1], gold[2], gold[3], 1 }, "border", 1)
  else
    local gem = U.rect(44, 25, 6, 6, { gold[1], gold[2], gold[3], 0.8 }, "border", 1, "gem")
    if gem.SetRotation then gem:SetRotation(math.rad(45)) end
  end
  local nav = { { "route", "Your route", "Route", "INV_Misc_Map_01" }, { "guides", "All routes", "Guides", "INV_Misc_Book_09" },
    { "dungeons", "Dungeons", "Dungeons", "INV_Misc_Head_Dragon_01" }, { "prep", "60 Prep", "60 Prep", "Achievement_Level_60" },
    { "log", "Quest log", "Quest log", "INV_Misc_Note_01" },
    { "party", "Party", "Party", "INV_Misc_GroupLooking" }, { "options", "Options", "Setup", "INV_Misc_Gear_01" } }
  -- the gold farms (Auction Codex's FarmGuide.lua) as guides you can load
  local GF = ns.auctionFarms
  if GF and GF.questBoard then
    table.insert(nav, 4, { "farms", "Farms", "Farms", "INV_Misc_Coin_02" })
  elseif sub == "farms" then
    sub = "route"
  end
  if GF then GF.boardOpen = sub == "farms" end -- a timed run's figures redraw while its page shows
  -- guide packs get their own entry once any pack (loaded or refused) is installed
  if #ns.guidePacks.packs() + #ns.guidePacks.rejected() > 0 then
    table.insert(nav, 4, { "packs", "Packs", "Packs", "INV_Misc_Book_06" })
  elseif sub == "packs" then
    sub = "guides"
  end
  if not Q.guideEnabled() then
    local keep = {}
    for _, entry in ipairs(nav) do if entry[1] == "route" or entry[1] == "prep" then keep[#keep + 1] = entry end end
    nav = keep
  end
  if not ns.renderMaxLevelPrep then
    for i, entry in ipairs(nav) do
      if entry[1] == "prep" then table.remove(nav, i); break end
    end
  end
  local bottom = 35
  for i, entry in ipairs(nav) do
    local y = 35 + (i - 1) * 42
    bottom = y + 38
    local active = sub == entry[1] or sub == "step" and entry[1] == "route"
    if sub == "guides" and librarySection and librarySection.category == "dungeon" then active = entry[1] == "dungeons" end
    if sub == "guides" and pageFrom == "prep" then active = entry[1] == "prep" end
    if active and own then
      U.slice(-3, y, 105, 36, "ribbon", nil, "border", 0)
    elseif active then
      U.rect(4, y, 86, 36, C.btnOn, "border")
      U.rect(4, y, 3, 36, C.gold, "border", 1)
    end
    if own then seal("Interface\\Icons\\" .. entry[4], 9, y + 9, 18)
    else glyph("Interface\\Icons\\" .. entry[4], 10, y + 10, 16) end
    U.T(entry[2], own and 33 or 32, y + 11, 57, "small", active and (own and C.slipInk or C.btnOnInk) or C.light)
    -- a count bubble on the icon's corner: quests ready to hand in, party members
    local n = counts[entry[1]]
    if n and n > 0 and not K.count(U, n > 9 and "9+" or tostring(n), 17, y + 2, entry[1] == "log" and C.green or nil) then
      disc(19, y + 2, 15, entry[1] == "log" and C.green or C.accent)
      U.T(n > 9 and "9+" or tostring(n), 19, y + 4, 15, "small", BADGE_INK, "CENTER")
    end
    U.hit(4, y, 86, 36, entry[2], nil, function()
      sub, librarySection, pageFrom = entry[1], nil, nil
      if sub == "route" then board.expanded = false end
      if sub == "route" then board.leg, board.areaPage = nil, nil end
      if sub == "guides" then guideView, board.routePage, board.band = "level", 1, nil end
      if sub == "dungeons" then board.dungeonPage = 1 end
      if sub == "log" then board.log = nil end
      if sub == "party" then board.member = nil end
      if sub == "options" then board.option = nil end
      if sub == "packs" then board.pack = nil end
      if sub == "farms" and ns.auctionFarms and ns.auctionFarms.questOpen then ns.auctionFarms.questOpen() end
      U.refreshTop()
    end, entry[3])
  end
  if selected then
    U.rect(12, bottom + 14, 70, 1, { gold[1], gold[2], gold[3], 0.35 }, "border")
    U.T("FOLLOWING", 8, bottom + 24, 78, "label", C.gold, "CENTER")
    U.T(excerpt(selected.title, 38), 10, bottom + 44, 74, "small", C.light, "CENTER")
  end
end

local function optionsBoard()
  local db, group = ns.db(), board.option
  local top = header("SET UP YOUR GUIDE",
    group and ({ route = "Your route", display = "Map and step window", helpers = "Quest and vendor helpers", party = "Party play" })[group] or "Guide options",
    group and "Back to options", function() board.option = nil; U.refreshTop() end)
  local function done()
    db.questSetupDone, setupOpen, sub, board.option = true, false, "route", nil
    ns.questRefresh(); U.refreshTop()
  end
  if not group then
    local icons = "Interface\\Icons\\"
    local y = top + menuCards({ { "route", "Your route", "Pace, dungeon pickups and elite decisions.", icons .. "INV_Misc_Map_01" },
      { "display", "Map and step window", "Arrow, map lines, size and quest buttons.", icons .. "INV_Misc_Spyglass_03" },
      { "helpers", "Helpers", "Quest conversations, travel and vendors.", icons .. "INV_Misc_Gear_01" },
      { "party", "Party play", "Sharing, progress and chat announcements.", icons .. "INV_Misc_GroupLooking" } },
      top, function(key) board.option = key; U.refreshTop() end)
    U.btn("Done", 0, y + 4, W, done, true)
    return y + 34
  end
  local y = top
  local function heading(s)
    y = y + U.T(s, 0, y, W, "label", C.gold) + 8
  end
  local function check(label, key, inverse, refresh)
    U.check(label, 0, y, inverse and not db[key] or not inverse and db[key], function()
      db[key] = not db[key]; if refresh then refresh() end; U.refresh()
    end)
    y = y + 28
  end
  if group == "route" then
    heading("QUEST GUIDANCE")
    y = y + U.segments(0, y, W, Q.GUIDANCE_LABELS, Q.guidanceIndex(), ns.setQuestGuidanceIndex, Q.GUIDANCE_TIPS) + 8
    heading("PACE")
    local every, fastest = db.questKeepGrey and db.questOptional, not db.questKeepGrey and not db.questOptional
    y = y + U.segments(0, y, W, { "Fastest", "Every quest" }, fastest and 1 or every and 2 or nil, function(i)
      db.questKeepGrey, db.questOptional = i == 2, i == 2; ns.updateQuestSettings()
    end) + 8
    y = y + U.T(every and "Keep grey pickups and optional errands." or fastest and "Focus on leveling; leave grey pickups and side errands out." or "Custom: see Settings", 0, y, W, "small", C.dim) + 18
    heading("DUNGEONS")
    y = y + dungeonChoices(0, y, W) + 8
    y = y + U.T("Planned runs add outdoor pickups. You choose when to enter.", 0, y, W, "small", C.dim) + 18
    heading("ELITE QUESTS")
    y = y + U.segments(0, y, W, Q.ELITE_LABELS, Q.eliteModeIndex(), function(i) Q.setEliteMode(i); ns.updateQuestSettings() end, Q.ELITE_TIPS) + 22
  elseif group == "helpers" then
    heading("QUEST CONVERSATIONS")
    check("Auto-accept", "questAutoAccept")
    check("Auto turn-in", "questAutoTurnin")
    check("Auto-fly and bind", "questAutoTravel")
    heading("VENDORS")
    check("Sell junk", "noAutoSell", true)
    check("Repair", "noAutoRepair", true)
    y = y + U.T("Hold Alt to pause these helpers for the current conversation.", 0, y, W, "small", C.dim) + 12
  elseif group == "display" then
    heading("MAP LINES")
    check("Minimap", "noMinimapLine", true, ns.questRefresh)
    check("World map", "noWorldMapLine", true, ns.questRefresh)
    heading("STEP WINDOW")
    U.btn("-", 0, y, 28, function() ns.setQuestViewerScale(-0.1); U.refresh() end).codexLabel = "Step window size -"
    U.T(math.floor((tonumber(db.questViewerScale) or 1) * 100 + 0.5) .. "%", 34, y + 4, 52, "body", C.light, "CENTER")
    U.btn("+", 92, y, 28, function() ns.setQuestViewerScale(0.1); U.refresh() end).codexLabel = "Step window size +"
    y = y + 34
    check("Compact", "questCompact", false, ns.questRefresh)
    local counts, ahead, lit = { 2, 5, 10 }, ns.questPreviewCount()
    for i, n in ipairs(counts) do if n == ahead then lit = i end end
    y = y + U.segments(0, y, W, { "2 steps", "5 steps", "10 steps" }, lit, function(i) ns.setQuestPreview(counts[i]); U.refresh() end) + 18
    if not lit then y = y + U.T(ahead .. " steps: see Settings", 0, y, W, "small", C.dim) + 12 end
    local top = y
    y = U.questButtonOptions(y + 12, 16, W - 32)
    U.box(0, top, W, y - top + 8, C.panel, C.edgeSoft)
    y = y + 20
  elseif group == "party" then
    check("Party steps", "noPartySteps", true, ns.questRefresh)
    U.check("Share quests", 0, y, ns.questSharing(), function() ns.toggleQuestSharing(); U.refresh() end); y = y + 28
    check("Ping together", "noPartyPing", true)
    heading("PARTY CHAT")
    check("Steps done", "questAnnounceSteps")
    check("Quest items", "questAnnounceItems")
    check("Progress", "questAnnounceProgress")
    check("Flights", "questAnnounceFlights")
  end
  U.btn("Done", 0, y + 6, W, done, true)
  return y + 42
end

local function logBoard(missed, ready)
  local count = 0
  for _ in pairs(Q.logEntries()) do count = count + 1 end
  local grey = #Q.greyPickups()
  local gossip = "Interface\\GossipFrame\\"
  local cards = { { "ready", "Ready to turn in", "Route quests you can hand in", gossip .. "ActiveQuestIcon", #ready },
    { "active", "In progress", "Every quest in your log", ns.art.kit() and "INV_Misc_Book_08" or gossip .. "AvailableQuestIcon", count },
    { "missed", "Missed pickups", "Earlier pickups and grey ones", gossip .. "AvailableQuestIcon", #missed + grey },
    { "cleanup", "Clean up", "Quests outside your route", gossip .. "VendorGossipIcon" } }
  local titles = {}
  for _, card in ipairs(cards) do titles[card[1]] = card[2] end
  local y = header("YOUR QUEST LOG", board.log and titles[board.log] or "What needs attention?",
    board.log and "Back to quest log", function() board.log = nil; U.refreshTop() end)
  if board.log == "active" then return renderActive(y) end
  if board.log == "cleanup" then return renderCleanup(y) end
  local gossipQuest = "Interface\\GossipFrame\\"
  if board.log == "ready" then return renderQueue(y, "Ready to turn in (" .. #ready .. ")", ready, "Ready",
    "No route quests are ready to turn in.", nil, "Nothing to hand in yet", gossipQuest .. "ActiveQuestIcon") end
  if board.log == "missed" then
    y = renderQueue(y, "Missed quests (" .. #missed .. ")", missed, "Pickup", "No earlier pickups match your level.", nil,
      "You haven't missed a thing", gossipQuest .. "AvailableQuestIcon")
    return renderQueue(y, "Outleveled (grey)", Q.greyPickups(), "Grey", "No grey pickups.", nil,
      "No grey pickups", gossipQuest .. "AvailableQuestIcon")
  end
  return y + menuCards(cards, y, function(key) board.log = key; U.refreshTop() end)
end

local function partyBoard()
  local rows = ns.partyInParty() and ns.partyRows(true) or {}
  local tally = #rows > 0 and ns.partyTally(rows)
  local y = header("ADVENTURE TOGETHER", board.member and ns.partyName(board.member) or "Your party",
    board.member and "Back to party", function() board.member = nil; U.refreshTop() end)
  if tally and not board.member then y = y + U.T(tally, 0, y, W, "small", C.gold) + 10 end
  if board.member then
    for _, r in ipairs(rows) do if r.name == board.member then y = memberCard(r, y); break end end
  elseif #rows == 0 then
    U.box(0, y, W, 112, C.panel, C.edgeSoft)
    glyph("Interface\\Icons\\INV_Misc_GroupLooking", 14, y + 14, 28)
    lineText("Ready when your party is.", 54, y + 18, W - 68, "head", C.light)
    U.T("You're not in a party. Group up with another Codex player to see each other's guide, quest goals and shared progress.",
      14, y + 56, W - 28, "body", C.dim)
    y = y + 124
  else
    local each = (W - 12) / 2
    for i, r in ipairs(rows) do
      local x, top = ((i - 1) % 2) * (each + 12), y + math.floor((i - 1) / 2) * 154
      U.box(x, top, each, 142, C.panel, r.status == "same" and C.accent or C.edgeSoft)
      U.T(excerpt(ns.partyName(r.name), 32) .. (r.leader and "  (leader)" or ""), x + 12, top + 12, each - 24, "head", C.light)
      lineText(r.where, x + 12, top + 38, each - 24, "small", C.gold)
      U.T(excerpt(r.codex and (r.guide .. ": " .. (r.label or "")) or r.offline and "Offline" or "Waiting for Codex progress", 72),
        x + 12, top + 63, each - 24, "small", C.light)
      lineText(r.goal or "", x + 12, top + 115, each - 24, "small", C.dim)
      U.hit(x, top, each, 142, ns.partyName(r.name), "Open this party member's guide and shared quests.", function() board.member = r.name; U.refreshTop() end, "Party member: " .. ns.partyName(r.name))
    end
    y = y + math.ceil(#rows / 2) * 154
  end
  local list = {}
  if #rows > 0 and not board.member then
    list[1] = { "Call the party to my step", function()
      local ok, why = ns.partyCall()
      if not ok and why then ns.sayAs("quests", why) end
    end, false, "Every party member with the Codex gets a card with your step; a click shows it in their step window." }
  end
  list[#list + 1] = { "Party settings", function() sub, board.option = "options", "party"; U.refreshTop() end }
  list[#list + 1] = { "Preview announcements", ns.previewQuestAnnouncements, false, "Preview privately; no party message is sent.",
    "Preview quest announcements" }
  return y + actions(y, list) + 4
end

local function render()
  local rows, sections, missed, level, selected, ready = Q.rows()
  local enabled = Q.guideEnabled()
  board.suggestions = {}
  if enabled then
    for _, section in ipairs(Q.suggestions(true)) do board.suggestions[section] = true end
  elseif sub ~= "prep" and not (sub == "guides" and librarySection) then
    sub = "route"
  end
  navigation(enabled and selected, { log = ready and #ready or nil,
    party = ns.partyInParty and ns.partyInParty() and #ns.partyRows(true) or nil })
  local canvasWidth = U.canvasSize()
  U, W = pageUI(108, 0, canvasWidth - 108), canvasWidth - 108
  local ok, height = pcall(function()
    if sub == "prep" then
      return ns.renderMaxLevelPrep(U, W, level, function(section)
        sub = "guides"
        showGuide(section, nil, "prep")
      end)
    end
    if not enabled and sub == "guides" and librarySection then return guidePage(rows, librarySection) end
    if not enabled then
      local prepOnly = Q.guidanceMode() == "prep"
      local y = U.sectionTitle(prepOnly and "Prep-only guidance" or "Quest guide off", 0)
      if ns.renderMaxLevelPrep then
        y = y + U.T("Use Max Level Prep alongside your preferred questing guide.", 0, y, W, "body", C.dim) + 12
      end
      U.btn("Enable Codex quest guide", 0, y, W, function()
        sub = "route"
        ns.setQuestGuideEnabled(true)
      end, true)
      return y + 34
    end
    if #sections == 0 then return U.T("Your character has no published route yet.", 0, 0, W, "body", C.dim) end
    if sub == "route" then return journey(rows, selected, Q.current()) end
    if sub == "guides" then return routeBoard(rows, sections, level, false) end
    if sub == "dungeons" then return routeBoard(rows, sections, level, true) end
    if sub == "packs" then return packsBoard(rows, sections, level) end
    if sub == "farms" and ns.auctionFarms and ns.auctionFarms.questBoard then return ns.auctionFarms.questBoard(U, W) end
    if sub == "options" then return optionsBoard() end
    if sub == "log" then return logBoard(missed, ready) end
    if sub == "party" then return partyBoard() end
    local y = header("STEP TOOLS", selected and Q.plain(selected.title) or "Your step", "Back to route",
      function() sub = "route"; U.refreshTop() end)
    y = Q.current() and stepCard(Q.current(), y) or (y + stepButtons(nil, 0, y, W) + 14)
    return renderStepView(Q.current(), selected, y)
  end)
  U, W = rootUI, canvasWidth
  if not ok then error(height) end
  local foot = height
  height = math.max(470, height + 8)
  if bookOn() then
    local _, viewport = U.canvasSize()
    Book.leather(U, C, 0, 0, canvasWidth, math.max(height, viewport or 0))
  end
  return height, foot, 108, sub == "party" and "company" or (sub == "dungeons" or sub == "prep") and "camp" or "signpost"
end

ns.addTab("quests", "Quests", render)

-- The step window's Quests button: the Step sub-tab.
function ns.openQuestStep()
  sub = "step"
  ns.openTab("quests")
  U.refreshTop()
end

-- The step window's completion bar opens the current guide's route.
function ns.openQuestRoute()
  sub = "route"
  ns.openTab("quests")
  U.refreshTop()
end

function ns.openQuestGuide(section, from)
  board.section, board.leg, board.stepPage, board.phase, board.bosses, board.bossPreview = nil, nil, 1, nil, nil, nil
  board.searchRow = nil
  sub, librarySection, query, draft, pageFrom = "guides", section, "", "", from
  ns.openTab("quests")
  U.refreshTop()
end
