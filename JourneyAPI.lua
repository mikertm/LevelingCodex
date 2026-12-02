-- JourneyAPI.lua: other addons in the Journey storybook (ADDON_API.md). AddonAPI.lua checks what an
-- addon registers; this file records its moments in the journal (kind "x:<source>:<kind>", the
-- entry's icon in e.xi and its source in e.xs), puts its kinds in the Story filters and map layers,
-- and draws its pages and Trophies sections with the documented drawing kit, each in pcall: a page
-- that fails shows a line on its sheet and the rest of the book draws on.
local _, ns = ...
local J = ns.journey
local A = ns.addonAPI
local JR = A.journey
local GP = ns.guidePacks

local SOURCE_MAX = 500 -- moments kept per source (the oldest go first)
local KEYS_MAX = 1000 -- remembered entry keys per source
local FILTER_INDEX = { quests = 2, battles = 3, fortunes = 4, fellowship = 5, travels = 6, deaths = 7, endgame = 8 }
local LAYER_KEY = { quests = "quests", battles = "battles", fortunes = "fortunes", fellowship = "fellowship",
  travels = "travels", deaths = "falls" }
local ERROR_INK = { 0.55, 0.12, 0.1, 1 }

-- An addon's moment shows its own icon wherever the book draws moments.
local momentIcon = J.momentIcon
function J.momentIcon(e)
  if type(e) == "table" and e.xi then return e.xi end
  if momentIcon then return momentIcon(e) end
end

-- Every moment written (ours and other addons'): JOURNEY_ENTRY(entry), a copy.
local add = J.add
function J.add(kind, text, detail, extra)
  local e = add(kind, text, detail, extra)
  if type(e) == "table" then
    local source, own = tostring(kind):match("^x:([^:]+):(.+)$")
    GP.fire("JOURNEY_ENTRY", { kind = own or kind, source = source, text = e.s, detail = e.d, who = e.who,
      level = e.l, time = e.t, mapID = e.m, x = e.x, y = e.y })
  end
  return e
end

local function addKinds(src)
  for _, k in pairs(src.kinds) do
    J.ICON[k.key] = k.icon or J.ICON.quest
    if k.keep then J.KEEP[k.key] = true end
    local fi = FILTER_INDEX[k.group]
    if fi and J.FILTER_KINDS and J.FILTER_KINDS[fi] then J.FILTER_KINDS[fi][k.key] = true end
    local lk = LAYER_KEY[k.group or "travels"]
    for _, layer in ipairs(J.LAYERS or {}) do
      if layer.key == lk and layer.kinds then layer.kinds[k.key] = true end
    end
  end
end

local function record(e)
  local j = J.data()
  local seen
  if e.key then
    if type(j.extKeys) ~= "table" then j.extKeys = {} end
    seen = type(j.extKeys[e.src]) == "table" and j.extKeys[e.src] or {}
    j.extKeys[e.src] = seen
    if seen[e.key] then return false, "already written (an entry with that key)" end
  end
  local ev = J.add(e.full, e.text, e.detail, { who = e.who, l = e.level, at = e.at })
  if type(ev) ~= "table" then return false, "the journal didn't take it" end
  ev.xs, ev.xi = e.src, e.icon
  if e.pin == false then ev.m, ev.x, ev.y = nil, nil, nil end
  if seen then
    seen[e.key] = true
    local n = 0
    for _ in pairs(seen) do n = n + 1 end
    if n > KEYS_MAX then j.extKeys[e.src] = { [e.key] = true } end
  end
  -- over the limit: the source's oldest moment goes
  local events, count, first = j.events, 0, nil
  for i, x in ipairs(events) do
    if x.xs == e.src then count = count + 1; first = first or i end
  end
  if count > SOURCE_MAX and first then table.remove(events, first) end
  ns.refreshTab("journey")
  return true
end

function JR.entries(src, limit)
  local out, events = {}, J.data().events
  for i = #events, 1, -1 do
    local e = events[i]
    if e.xs == src.id then
      out[#out + 1] = { kind = tostring(e.k):match("^x:[^:]+:(.+)$") or e.k, text = e.s, detail = e.d, who = e.who,
        level = e.l, time = e.t, mapID = e.m, x = e.x, y = e.y }
      if #out >= limit then break end
    end
  end
  return out
end

-- The journal is open: write what waited, then record straight away.
local startJourney = ns.startJourney
function ns.startJourney()
  startJourney()
  if JR.record then return end
  JR.record = record
  local waiting = JR.pending
  JR.pending = {}
  for _, e in ipairs(waiting) do pcall(record, e) end
end

local function ctx() return { level = UnitLevel("player"), theme = LevelingCodexAPI.GetTheme() } end

local function failed(U, C, W, p, y)
  return U.T((p.title or "This part") .. " comes from another addon and hit an error: " .. (p.lastError or "?"),
    0, y, W, "small", ERROR_INK) + 6
end

-- A page: draw(left, right, ctx) with a kit per sheet, each returning how tall it drew.
local function pageDraw(p)
  return function(V, y)
    local L, R = V.L, V.R
    if p.stopped then return y + failed(L.U, L.C, L.W, p, y), y end
    local left = A.kit(L.U, L.C, L.W, y, p, L.C.ink)
    local right = A.kit(R.U, R.C, R.W, y, p, R.C.ink)
    local ok, lh, rh = A.call(p, "draw", p.draw, left, right, ctx())
    if not ok then return y + failed(L.U, L.C, L.W, p, y), y end
    return y + math.max(0, tonumber(lh) or 0), y + math.max(0, tonumber(rh) or 0)
  end
end

local function onPage(p)
  if J.hasPage and J.hasPage(p.title) then
    p.stopped, p.lastError = true, "a page called " .. p.title .. " is already in the book"
    return
  end
  J.addPage(p.title, p.tip or ("Added by " .. (p.author or "another addon") .. "."), pageDraw(p), p.after)
end

-- A Trophies section: its heading, then draw(column, ctx) -> height.
local function trophyDraw(p)
  return function(V, y)
    local U, C, W = V.U, V.C, V.W
    y = y + U.sectionTitle(p.title, y, p.subtitle)
    if p.stopped then return y + failed(U, C, W, p, y) end
    local ok, h = A.call(p, "draw", p.draw, A.kit(U, C, W, y, p, C.ink), ctx())
    if not ok then return y + failed(U, C, W, p, y) end
    return y + math.max(0, tonumber(h) or 0) + 8
  end
end

local function onTrophy(p)
  J.moreTrophies = J.moreTrophies or {}
  J.moreTrophies[#J.moreTrophies + 1] = trophyDraw(p)
end

-- What registered before this module loaded, then whatever comes later.
JR.onSource, JR.onPage, JR.onTrophy = addKinds, onPage, onTrophy
for _, src in ipairs(JR.sourceOrder) do addKinds(src) end
for _, p in ipairs(JR.pageOrder or {}) do onPage(p) end
local trophies = {}
for _, p in pairs(JR.trophies) do trophies[#trophies + 1] = p end
table.sort(trophies, function(a, b) return a.id < b.id end)
for _, p in ipairs(trophies) do onTrophy(p) end
