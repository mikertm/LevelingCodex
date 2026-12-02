-- AddonAPI.lua: the public API for other addons' tabs and Journey entries (ADDON_API.md).
-- LevelingCodexAPI.RegisterTab adds a tab to the /codex window (in the Add-ons group of the tab row);
-- the RegisterJourney* calls and AddJourneyEntry let an addon write into the Journey storybook
-- (JourneyAPI.lua in the Journey module draws and records them; registrations made before it loads
-- wait here). Every call checks its input and says what's wrong; every callback runs in pcall, so a
-- broken addon shows an error card in its own tab, never an error in the Codex.
local _, ns = ...

local TAB_API_VERSION, JOURNEY_API_VERSION = 1, 1
local MAX_TABS, MAX_ERRORS, STOP_AFTER = 12, 25, 3
local API = LevelingCodexAPI
API.TAB_API_VERSION, API.JOURNEY_API_VERSION = TAB_API_VERSION, JOURNEY_API_VERSION

local GP = ns.guidePacks
for _, ev in ipairs({ "TAB_SHOWN", "TAB_HIDDEN", "THEME_CHANGED", "JOURNEY_ENTRY" }) do GP.addEvent(ev) end

-- ---------------------------------------------------------------------------
-- Checks (the guide pack API's wording)
-- ---------------------------------------------------------------------------

local function show(v)
  if type(v) == "string" then
    local s = #v > 24 and (v:sub(1, 24) .. "...") or v
    return '"' .. s:gsub("[^ -~]", "?"):gsub("|", "?") .. '"'
  end
  if type(v) == "number" or type(v) == "boolean" then return tostring(v) end
  return "a " .. type(v)
end

local function identifier(value)
  return type(value) == "string" and #value <= 48 and value:match("^[%a][%w_%-]*$") ~= nil
end

local function badText(value, limit)
  if type(value) ~= "string" then return "must be text, got " .. show(value) end
  if not value:find("%S") then return "is empty" end
  if #value > limit then return "is " .. #value .. " characters long (up to " .. limit .. ")" end
  local at = value:find("[^ -~]")
  if at then return "has a character WoW's font can't draw at position " .. at .. " (use plain ASCII: straight quotes, -, ->)" end
  if value:find("|", 1, true) then return "has a | (WoW keeps it for text colours and links)" end
end

local function badIcon(value)
  if type(value) == "number" then
    if value % 1 ~= 0 or value < 1 then return "must be a texture path, an icon name or a file ID, got " .. value end
    return
  end
  if type(value) ~= "string" or value == "" or #value > 200 or value:find("[^ -~]") then
    return "must be a texture path, an icon name or a file ID, got " .. show(value)
  end
end

local function badChoice(value, list)
  for _, v in ipairs(list) do if value == v then return end end
  return "is " .. show(value) .. "; use one of " .. table.concat(list, ", ")
end

-- A name from another addon, safe to print (ASCII, no |).
local function safeName(v, fallback)
  if type(v) ~= "string" or v == "" then return fallback end
  return (v:sub(1, 40):gsub("[^ -~]", "?"):gsub("|", "/"))
end

local function copyList(list)
  local out = {}
  for i, v in ipairs(list or {}) do out[i] = v end
  return out
end

-- The checker for one registration: fail(field, why), warn(text), and the lists.
local function checker()
  local errors, warnings = {}, {}
  local function fail(field, why)
    if not why then return end
    if #errors < MAX_ERRORS then errors[#errors + 1] = (field and (field .. " ") or "") .. why
    elseif #errors == MAX_ERRORS then errors[#errors + 1] = "(more problems not listed)" end
    return true
  end
  local function unknown(t, allowed, where)
    for k in pairs(t) do
      if not allowed[k] and #warnings < MAX_ERRORS then
        warnings[#warnings + 1] = (where or "") .. "unknown field " .. show(k) .. " is ignored"
      end
    end
  end
  return fail, unknown, errors, warnings
end

local function fieldSet(list)
  local out = {}
  for f in list:gmatch("%S+") do out[f] = true end
  return out
end

-- Every (field, check) of a spec's common fields: the API version, the text and the icon.
local function common(spec, fail, version, titleLimit)
  if spec.apiVersion ~= version then fail("apiVersion", "must be " .. version .. ", got " .. show(spec.apiVersion)) end
  fail("title", badText(spec.title, titleLimit))
  if spec.author ~= nil then fail("author", badText(spec.author, 40)) end
  if spec.version ~= nil then fail("version", badText(spec.version, 20)) end
  if spec.tip ~= nil then fail("tip", badText(spec.tip, 200)) end
  if spec.icon ~= nil then fail("icon", badIcon(spec.icon)) end
end

-- ---------------------------------------------------------------------------
-- Running another addon's code
-- ---------------------------------------------------------------------------

local A = {} -- what other files of the Codex use (ns.addonAPI)
ns.addonAPI = A
A.said = {}

local function shortError(err)
  local text = ns.plain(tostring(err or "unknown error")):gsub("|", "/")
  text = text:gsub("^Interface[/\\]AddOns[/\\]", "")
  return #text > 300 and (text:sub(1, 300) .. "...") or text
end

-- Call fn(...) for an owner ({ title, errors, lastError, stopped }): the results, or nil after
-- noting the error (said in chat once per owner a session).
function A.call(owner, what, fn, ...)
  if type(fn) ~= "function" then return true end
  local args, n = { ... }, select("#", ...)
  local results = { pcall(function() return fn(unpack(args, 1, n)) end) }
  if results[1] then return unpack(results, 1, table.maxn(results)) end
  local err = shortError(results[2])
  owner.errors = (owner.errors or 0) + 1
  owner.lastError = what .. ": " .. err
  if owner.errors >= STOP_AFTER then owner.stopped = true end
  if not A.said[owner] then
    A.said[owner] = true
    ns.say((owner.kindLabel or "the") .. " " .. ns.WHITE .. owner.title .. "|r hit an error (" .. what .. "): " .. err)
  end
  return false
end

-- ---------------------------------------------------------------------------
-- The drawing kit another addon gets: a fixed, documented set of calls over the window's helpers
-- (ns.ui or a Journey column view). y grows downwards from `dy`; colours are palette names
-- ("gold", "ink", ...) or { r, g, b, a }. Clicks run through A.call.
-- ---------------------------------------------------------------------------

local STYLES = { title = true, head = true, label = true, small = true, body = true, reading = true, mono = true }

local function num(v, what, fn)
  local n = tonumber(v)
  if not n then error(fn .. ": " .. what .. " must be a number, got " .. show(v), 3) end
  return n
end

function A.kit(U, C, W, dy, owner, light)
  dy = dy or 0
  light = light or C.ink or C.light
  local function color(c, fallback)
    if type(c) == "string" then return C[c] or fallback or light end
    if type(c) == "table" then
      return { tonumber(c[1]) or 1, tonumber(c[2]) or 1, tonumber(c[3]) or 1, tonumber(c[4]) or 1 }
    end
    return fallback or light
  end
  local function click(what, fn)
    if type(fn) ~= "function" then return nil end
    return function(...) A.call(owner, what, fn, ...) end
  end
  local function text(s, limit)
    s = ns.plain(tostring(s == nil and "" or s)):gsub("[^ -~\n]", "?")
    return #s > limit and s:sub(1, limit) or s
  end
  local kit = { width = W }
  function kit.color(name)
    local c = color(name)
    return c[1], c[2], c[3], c[4] or 1
  end
  function kit.text(s, x, y, w, style, c, justify)
    if style ~= nil and not STYLES[style] then error("text: style " .. show(style) .. " is not one of title, head, label, small, body, reading, mono", 2) end
    if justify ~= nil and justify ~= "LEFT" and justify ~= "CENTER" and justify ~= "RIGHT" then justify = nil end
    local h = U.T(text(s, 4000), num(x, "x", "text"), num(y, "y", "text") + dy, num(w or W, "width", "text"), style or "body", color(c), justify)
    return h
  end
  function kit.heading(s, y, sub)
    return U.sectionTitle(text(s, 80), num(y, "y", "heading") + dy, sub ~= nil and text(sub, 120) or nil)
  end
  function kit.card(x, y, w, h, kind)
    U.box(num(x, "x", "card"), num(y, "y", "card") + dy, num(w, "width", "card"), num(h, "height", "card"),
      kind == "parchment" and C.parch or C.panel)
  end
  function kit.rect(x, y, w, h, c)
    U.rect(num(x, "x", "rect"), num(y, "y", "rect") + dy, num(w, "width", "rect"), num(h, "height", "rect"), color(c, C.gold))
  end
  function kit.line(x1, y1, x2, y2, c, thick)
    U.line(num(x1, "x1", "line"), num(y1, "y1", "line") + dy, num(x2, "x2", "line"), num(y2, "y2", "line") + dy,
      color(c, C.gold), tonumber(thick) or 2)
  end
  function kit.icon(tex, x, y, size, tipTitle, tipText, onClick)
    local f = U.icon(type(tex) == "number" and tex or text(tex, 200), num(x, "x", "icon"), num(y, "y", "icon") + dy,
      num(size or 24, "size", "icon"), tipTitle and text(tipTitle, 120) or nil, tipText and text(tipText, 600) or nil)
    if f then f:SetScript("OnClick", click("icon click", onClick)); f.codexLabel = tipTitle and text(tipTitle, 120) or nil end
  end
  function kit.button(label, x, y, w, onClick, tip, lit)
    local b = U.btn(text(label, 60), num(x, "x", "button"), num(y, "y", "button") + dy, num(w or 120, "width", "button"),
      click("button " .. text(label, 60), onClick), lit and true or false, tip and text(tip, 300) or nil)
    if b then b.codexLabel = text(label, 60) end
    return 22
  end
  function kit.check(label, x, y, on, onClick, tip)
    U.check(text(label, 80), num(x, "x", "check"), num(y, "y", "check") + dy, on and true or false,
      click("check " .. text(label, 80), onClick), tip and text(tip, 300) or nil)
    return 24
  end
  function kit.choices(x, y, w, labels, lit, onPick, tips)
    if type(labels) ~= "table" or #labels == 0 or #labels > 8 then error("choices: labels must be a list of 1-8 names", 2) end
    local names, notes = {}, {}
    for i, l in ipairs(labels) do names[i] = text(l, 40); notes[i] = type(tips) == "table" and tips[i] and text(tips[i], 300) or nil end
    local pick = click("choice", onPick)
    return U.segments(num(x, "x", "choices"), num(y, "y", "choices") + dy, num(w, "width", "choices"), names, tonumber(lit),
      function(i) if pick then pick(i) end end, notes)
  end
  function kit.hit(x, y, w, h, tipTitle, tipText, onClick, label)
    U.hit(num(x, "x", "hit"), num(y, "y", "hit") + dy, num(w, "width", "hit"), num(h, "height", "hit"),
      tipTitle and text(tipTitle, 120) or nil, tipText and text(tipText, 600) or nil, click("click", onClick), label and text(label, 80) or nil)
  end
  return kit
end

-- ---------------------------------------------------------------------------
-- Tabs
-- ---------------------------------------------------------------------------

local tabs, tabOrder, refusedTabs = {}, {}, {}
local TAB_FIELDS = fieldSet("apiVersion title icon tip author version layout width height header draw create OnShow OnHide OnThemeChanged")
local LAYOUTS, WIDTHS, HEIGHTS = { "page", "canvas" }, { "standard", "wide" }, { "auto", "fill" }
ns.wideTabs, ns.tallTabs = {}, {}

local function readTab(id, spec)
  local fail, unknown, errors, warnings = checker()
  if not identifier(id) then fail("id", "must be a name of letters, digits, _ and - (starting with a letter, up to 48), got " .. show(id)) end
  if type(spec) ~= "table" then fail(nil, "the spec must be a table, got " .. show(spec)); return false, errors, warnings end
  unknown(spec, TAB_FIELDS)
  common(spec, fail, TAB_API_VERSION, 24)
  if spec.layout ~= nil then fail("layout", badChoice(spec.layout, LAYOUTS)) end
  if spec.width ~= nil then fail("width", badChoice(spec.width, WIDTHS)) end
  if spec.height ~= nil then fail("height", badChoice(spec.height, HEIGHTS)) end
  if spec.header ~= nil and type(spec.header) ~= "boolean" then fail("header", "must be true or false, got " .. show(spec.header)) end
  if type(spec.draw) ~= "function" then fail("draw", "must be a function, got " .. show(spec.draw)) end
  for _, f in ipairs({ "create", "OnShow", "OnHide", "OnThemeChanged" }) do
    if spec[f] ~= nil and type(spec[f]) ~= "function" then fail(f, "must be a function, got " .. show(spec[f])) end
  end
  if spec.create ~= nil and spec.layout ~= "canvas" then
    warnings[#warnings + 1] = "create is only called for layout = \"canvas\""
  end
  return #errors == 0, errors, warnings
end

-- What a tab's draw gets besides its kit: { id, width, height, level, theme }.
local function tabContext(t, level)
  local w, h = ns.ui.canvasSize()
  return { id = t.id, width = w, height = h, level = level or UnitLevel("player"), theme = API.GetTheme() }
end

local HEADER_H = 46

local function errorCard(U, C, W, t, y)
  local text = "This tab comes from another addon and stopped after an error. The rest of the Codex is fine."
  U.box(0, y, W, 112, C.panel, C.edge)
  U.T(t.title .. " hit an error", 14, y + 12, W - 28, "head", { 1, 0.45, 0.35, 1 })
  local h = U.T(text, 14, y + 38, W - 28, "small", C.dim)
  U.T(t.lastError or "", 14, y + 44 + h, W - 28, "small", C.light)
  local b = U.btn("Try again", W - 134, y + 82, 120, function()
    t.errors, t.stopped, t.lastError = 0, false, nil
    A.said[t] = nil
    U.refresh()
  end, true, "Run the tab again.")
  if b then b.codexLabel = "Try again" end
  return y + 124
end

local function header(U, C, W, t)
  if t.icon then U.icon(t.icon, 0, 0, 32, t.title, t.tip) end
  local x = t.icon and 42 or 0
  U.T(t.title, x, 2, W - x - 200, "head", C.gold)
  local by = t.author and ("by " .. t.author .. (t.version and ("  -  " .. t.version) or "")) or t.version
  if by then U.T(by, x, 24, W - x, "small", C.dim) end
  U.T("Add-on tab", W - 200, 6, 200, "small", C.dim, "RIGHT")
  local rule = U.rect(0, HEADER_H - 8, W, 1, { 1, 1, 1, 1 }, "border", nil, "fade")
  ns.fade(rule, "HORIZONTAL", C.gold[1], C.gold[2], C.gold[3], 0.7, 0)
  return HEADER_H
end

-- The canvas frame (layout "canvas"): one per tab, kept across window rebuilds, on the page.
local function canvasFor(t)
  local pageFrame = ns.ui.pageFrame()
  if not t.canvas then
    t.canvas = CreateFrame("Frame", nil, pageFrame)
    t.canvas:Hide()
  elseif t.canvas:GetParent() ~= pageFrame then
    t.canvas:SetParent(pageFrame)
  end
  local c = t.canvas
  c:ClearAllPoints()
  c:SetPoint("TOPLEFT", pageFrame, "TOPLEFT", 8, -(10 + (t.header and HEADER_H or 0)))
  c:SetPoint("BOTTOMRIGHT", pageFrame, "BOTTOMRIGHT", -8, 10)
  c:SetFrameLevel(pageFrame:GetFrameLevel() + 10)
  return c
end

local function render(t, level)
  local U, C = ns.ui, ns.C
  local W = U.W
  local y = t.header and header(U, C, W, t) or 0
  if t.stopped then return errorCard(U, C, W, t, y) end
  local ctx = tabContext(t, level)
  if t.layout == "canvas" then
    U.hideScroll()
    local c = canvasFor(t)
    ctx.height = math.max(0, ctx.height - y)
    if not t.created then
      t.created = true
      if not A.call(t, "create", t.create, c, ctx) then t.created = false; c:Hide(); return errorCard(U, C, W, t, y) end
    end
    c:Show()
    if not A.call(t, "draw", t.draw, c, ctx) then c:Hide(); return errorCard(U, C, W, t, y) end
    return y
  end
  ctx.height = math.max(0, ctx.height - y)
  local kit = A.kit(U, C, W, y, t, C.light)
  local ok, h = A.call(t, "draw", t.draw, kit, ctx)
  if not ok then return errorCard(U, C, W, t, y) end
  return y + math.max(0, tonumber(h) or 0)
end

-- The window draws a tab (or hides: key nil): canvases follow, and OnShow / OnHide fire on a change.
local shownKey
function ns.onTabDraw(key)
  for k, t in pairs(tabs) do
    if t.canvas and k ~= key then t.canvas:Hide() end
  end
  if key == shownKey then return end
  local was = shownKey and tabs[shownKey]
  shownKey = key
  if was then
    A.call(was, "OnHide", was.OnHide)
    GP.fire("TAB_HIDDEN", was.id)
  end
  local now = key and tabs[key]
  if now then
    -- after this draw, so the tab's frames exist
    ns.after(0, function()
      if shownKey ~= key then return end
      A.call(now, "OnShow", now.OnShow, tabContext(now))
      GP.fire("TAB_SHOWN", now.id)
    end)
  end
end

function ns.addonTabsThemeChanged()
  local theme = API.GetTheme()
  for _, t in ipairs(tabOrder) do A.call(t, "OnThemeChanged", t.OnThemeChanged, theme) end
  GP.fire("THEME_CHANGED", theme)
end

local function tabKey(id) return "addon:" .. id:lower() end

-- Register a tab: true, or false, the first problem, every problem (a list).
function API.RegisterTab(id, spec)
  local ok, errors, warnings = readTab(id, spec)
  local title = safeName(type(spec) == "table" and spec.title, safeName(id, "?"))
  local function refuse(list)
    refusedTabs[#refusedTabs + 1] = { id = safeName(id, "?"), title = title, errors = list }
    return false, list[1], copyList(list)
  end
  if ok and tabs[tabKey(id)] then return refuse({ "a tab with the id " .. show(id) .. " is already registered" }) end
  if ok and #tabOrder >= MAX_TABS then return refuse({ "Codex takes up to " .. MAX_TABS .. " add-on tabs" }) end
  if not ok then return refuse(errors) end
  local key = tabKey(id)
  local t = { id = id, key = key, title = spec.title, icon = spec.icon, tip = spec.tip, author = spec.author,
    version = spec.version, layout = spec.layout or "page", header = spec.header ~= false, draw = spec.draw,
    create = spec.create, OnShow = spec.OnShow, OnHide = spec.OnHide, OnThemeChanged = spec.OnThemeChanged,
    warnings = warnings, errors = 0, kindLabel = "the add-on tab" }
  tabs[key], tabOrder[#tabOrder + 1] = t, t
  ns.wideTabs[key] = spec.width == "wide" or nil
  ns.tallTabs[key] = spec.height == "fill" or nil
  ns.addAddonTab(key, spec.title, function(level) return render(t, level) end)
  return true
end

function API.ValidateTab(id, spec)
  local ok, errors, warnings = readTab(id, spec)
  return ok, copyList(errors), copyList(warnings)
end

-- Draw the tab again (when your data changed), only while it shows.
function API.RefreshTab(id)
  local t = type(id) == "string" and tabs[tabKey(id)]
  if not t then return false end
  ns.refreshTab(t.key)
  return true
end

function API.OpenTab(id)
  local t = type(id) == "string" and tabs[tabKey(id)]
  if not t then return false, "no tab " .. show(id) end
  ns.openTab(t.key)
  return true
end

function API.IsTabShown(id)
  local t = type(id) == "string" and tabs[tabKey(id)]
  return t ~= nil and ns.ui.shownTab and ns.ui.shownTab() == t.key or false
end

-- The tabs Codex knows: { id, title, author, version, loaded, problems, error }.
function API.GetTabs()
  local out = {}
  for _, t in ipairs(tabOrder) do
    out[#out + 1] = { id = t.id, title = t.title, author = t.author, version = t.version, loaded = true,
      problems = copyList(t.warnings), error = t.lastError }
  end
  for _, bad in ipairs(refusedTabs) do
    out[#out + 1] = { id = bad.id, title = bad.title, loaded = false, problems = copyList(bad.errors) }
  end
  return out
end

-- ---------------------------------------------------------------------------
-- The Journey: sources (their kinds of moment), entries, pages and trophy sections. Checked here;
-- JourneyAPI.lua (the Journey module) records and draws them (A.journey).
-- ---------------------------------------------------------------------------

local JOURNEY = { sources = {}, sourceOrder = {}, pages = {}, trophies = {}, refused = {}, pending = {} }
A.journey = JOURNEY
local GROUPS = { "quests", "battles", "fortunes", "fellowship", "travels", "deaths", "endgame" }
local SOURCE_FIELDS = fieldSet("apiVersion title icon tip author version kinds")
local KIND_FIELDS = fieldSet("label icon group keep")
local ENTRY_FIELDS = fieldSet("kind text detail icon who level mapID x y pin key")
local PAGE_FIELDS = fieldSet("apiVersion title tip icon author version after draw")
local TROPHY_FIELDS = fieldSet("apiVersion title tip icon author version subtitle draw")
local PENDING_MAX, PER_MINUTE = 100, 20

local function refuseJourney(what, id, spec, list)
  local title = safeName(type(spec) == "table" and spec.title, safeName(id, "?"))
  JOURNEY.refused[#JOURNEY.refused + 1] = { what = what, id = safeName(id, "?"), title = title, errors = list }
  return false, list[1], copyList(list)
end

local function readSource(id, spec)
  local fail, unknown, errors, warnings = checker()
  if not identifier(id) then fail("id", "must be a name of letters, digits, _ and - (starting with a letter, up to 48), got " .. show(id)) end
  if type(spec) ~= "table" then fail(nil, "the spec must be a table, got " .. show(spec)); return false, errors, warnings end
  unknown(spec, SOURCE_FIELDS)
  common(spec, fail, JOURNEY_API_VERSION, 40)
  local kinds, n = spec.kinds, 0
  if type(kinds) ~= "table" then fail("kinds", "must be a table of kinds, got " .. show(kinds))
  else
    for name, k in pairs(kinds) do
      n = n + 1
      local where = "kinds." .. tostring(name) .. ": "
      if not (type(name) == "string" and #name <= 24 and name:match("^[%a][%w_]*$")) then
        fail("kinds", "has the name " .. show(name) .. " (letters, digits and _, up to 24)")
      elseif type(k) ~= "table" then fail(where, "must be a table, got " .. show(k))
      else
        unknown(k, KIND_FIELDS, where)
        fail(where .. "label", badText(k.label, 24))
        if k.icon ~= nil then fail(where .. "icon", badIcon(k.icon)) end
        if k.group ~= nil then fail(where .. "group", badChoice(k.group, GROUPS)) end
        if k.keep ~= nil and type(k.keep) ~= "boolean" then fail(where .. "keep", "must be true or false") end
      end
    end
    if n == 0 or n > 20 then fail("kinds", "must name 1-20 kinds, got " .. n) end
  end
  return #errors == 0, errors, warnings
end

function API.RegisterJourneySource(id, spec)
  local ok, errors, warnings = readSource(id, spec)
  if ok and JOURNEY.sources[id:lower()] then errors = { "a source with the id " .. show(id) .. " is already registered" }; ok = false end
  if not ok then return refuseJourney("source", id, spec, errors) end
  local src = { id = id:lower(), title = spec.title, icon = spec.icon, tip = spec.tip, author = spec.author, version = spec.version,
    kinds = {}, warnings = warnings, recent = {}, kindLabel = "the Journey source" }
  for name, k in pairs(spec.kinds) do
    src.kinds[name] = { label = k.label, icon = k.icon or spec.icon, group = k.group, keep = k.keep == true,
      key = "x:" .. src.id .. ":" .. name }
  end
  JOURNEY.sources[src.id], JOURNEY.sourceOrder[#JOURNEY.sourceOrder + 1] = src, src
  if JOURNEY.onSource then JOURNEY.onSource(src) end
  return true
end

-- Check an entry against its source: the entry to record, or nil and why.
local function readEntry(src, entry)
  local fail, unknown, errors = checker()
  if type(entry) ~= "table" then return nil, "the entry must be a table, got " .. show(entry) end
  unknown(entry, ENTRY_FIELDS)
  local kind = src.kinds[entry.kind]
  if not kind then
    local names = {}
    for name in pairs(src.kinds) do names[#names + 1] = name end
    table.sort(names)
    fail("kind", "is " .. show(entry.kind) .. "; this source has " .. table.concat(names, ", "))
  end
  fail("text", badText(entry.text, 200))
  if entry.detail ~= nil then fail("detail", badText(entry.detail, 300)) end
  if entry.who ~= nil then fail("who", badText(entry.who, 48)) end
  if entry.icon ~= nil then fail("icon", badIcon(entry.icon)) end
  if entry.key ~= nil then fail("key", badText(entry.key, 64)) end
  if entry.level ~= nil and (type(entry.level) ~= "number" or entry.level % 1 ~= 0 or entry.level < 1 or entry.level > 60) then
    fail("level", "must be a whole number from 1 to 60, got " .. show(entry.level))
  end
  if entry.pin ~= nil and type(entry.pin) ~= "boolean" then fail("pin", "must be true or false") end
  local hasPoint = entry.mapID ~= nil or entry.x ~= nil or entry.y ~= nil
  if hasPoint then
    if type(entry.mapID) ~= "number" or entry.mapID % 1 ~= 0 or entry.mapID < 1 then fail("mapID", "must be a map ID, got " .. show(entry.mapID)) end
    for _, axis in ipairs({ "x", "y" }) do
      local v = entry[axis]
      if type(v) ~= "number" or v < 0 or v > 100 then fail(axis, "must be a map coordinate from 0 to 100, got " .. show(v)) end
    end
  end
  if #errors > 0 then return nil, errors[1] end
  return { src = src.id, kind = entry.kind, full = kind.key, text = entry.text, detail = entry.detail, who = entry.who,
    icon = entry.icon or kind.icon, level = entry.level, key = entry.key, pin = entry.pin,
    at = hasPoint and { entry.mapID, entry.x, entry.y } or nil }
end

-- Write a moment: true, or false and why. Waits for the journal before login (up to 100).
function API.AddJourneyEntry(sourceID, entry)
  local src = type(sourceID) == "string" and JOURNEY.sources[sourceID:lower()]
  if not src then return false, "no Journey source " .. show(sourceID) .. " (RegisterJourneySource first)" end
  local e, why = readEntry(src, entry)
  if not e then return false, why end
  local t = GetTime and GetTime() or 0
  local recent = src.recent
  while recent[1] and t - recent[1] > 60 do table.remove(recent, 1) end
  if #recent >= PER_MINUTE then return false, "more than " .. PER_MINUTE .. " entries a minute from one source" end
  recent[#recent + 1] = t
  if JOURNEY.record then return JOURNEY.record(e) end
  if ns.started and not ns.startJourney then return false, "the Journey module isn't loaded" end
  if #JOURNEY.pending >= PENDING_MAX then return false, "the journal isn't open yet and " .. PENDING_MAX .. " entries already wait" end
  JOURNEY.pending[#JOURNEY.pending + 1] = e
  return true
end

-- Your source's moments, newest first: { kind, text, detail, who, level, time, mapID, x, y } (copies).
function API.GetJourneyEntries(sourceID, limit)
  local src = type(sourceID) == "string" and JOURNEY.sources[sourceID:lower()]
  if not (src and JOURNEY.entries) then return {} end
  return JOURNEY.entries(src, tonumber(limit) or 50)
end

local function readPart(id, spec, fields, limit, what)
  local fail, unknown, errors, warnings = checker()
  if not identifier(id) then fail("id", "must be a name of letters, digits, _ and - (starting with a letter, up to 48), got " .. show(id)) end
  if type(spec) ~= "table" then fail(nil, "the spec must be a table, got " .. show(spec)); return false, errors, warnings end
  unknown(spec, fields)
  common(spec, fail, JOURNEY_API_VERSION, limit)
  if type(spec.draw) ~= "function" then fail("draw", "must be a function, got " .. show(spec.draw)) end
  if spec.after ~= nil then fail("after", badText(spec.after, 24)) end
  if spec.subtitle ~= nil then fail("subtitle", badText(spec.subtitle, 60)) end
  return #errors == 0, errors, warnings
end

-- A page of the book (a ribbon of its own): draw(left, right, ctx) -> leftHeight, rightHeight.
function API.RegisterJourneyPage(id, spec)
  local ok, errors, warnings = readPart(id, spec, PAGE_FIELDS, 20, "page")
  if ok and JOURNEY.pages[id:lower()] then errors = { "a page with the id " .. show(id) .. " is already registered" }; ok = false end
  if not ok then return refuseJourney("page", id, spec, errors) end
  local p = { id = id:lower(), title = spec.title, tip = spec.tip, after = spec.after, author = spec.author, draw = spec.draw,
    warnings = warnings, errors = 0, kindLabel = "the Journey page" }
  JOURNEY.pages[p.id] = p
  JOURNEY.pageOrder = JOURNEY.pageOrder or {}
  JOURNEY.pageOrder[#JOURNEY.pageOrder + 1] = p
  if JOURNEY.onPage then JOURNEY.onPage(p) end
  return true
end

-- A section on the Trophies page: draw(column, ctx) -> height.
function API.RegisterJourneyTrophy(id, spec)
  local ok, errors, warnings = readPart(id, spec, TROPHY_FIELDS, 40, "trophy")
  if ok and JOURNEY.trophies[id:lower()] then errors = { "a trophy section with the id " .. show(id) .. " is already registered" }; ok = false end
  if not ok then return refuseJourney("trophy", id, spec, errors) end
  local p = { id = id:lower(), title = spec.title, subtitle = spec.subtitle, author = spec.author, draw = spec.draw,
    warnings = warnings, errors = 0, kindLabel = "the Journey trophy section" }
  JOURNEY.trophies[p.id] = p
  if JOURNEY.onTrophy then JOURNEY.onTrophy(p) end
  return true
end

function API.ValidateJourneySource(id, spec)
  local ok, errors, warnings = readSource(id, spec)
  return ok, copyList(errors), copyList(warnings)
end

-- Everything registered for the Journey: { what, id, title, loaded, problems, error }.
function API.GetJourneyParts()
  local out = {}
  for _, s in ipairs(JOURNEY.sourceOrder) do
    out[#out + 1] = { what = "source", id = s.id, title = s.title, loaded = true, problems = copyList(s.warnings), error = s.lastError }
  end
  for _, p in ipairs(JOURNEY.pageOrder or {}) do
    out[#out + 1] = { what = "page", id = p.id, title = p.title, loaded = true, problems = copyList(p.warnings), error = p.lastError }
  end
  local trophies = {}
  for _, p in pairs(JOURNEY.trophies) do trophies[#trophies + 1] = p end
  table.sort(trophies, function(a, b) return a.id < b.id end)
  for _, p in ipairs(trophies) do
    out[#out + 1] = { what = "trophy", id = p.id, title = p.title, loaded = true, problems = copyList(p.warnings), error = p.lastError }
  end
  for _, bad in ipairs(JOURNEY.refused) do
    out[#out + 1] = { what = bad.what, id = bad.id, title = bad.title, loaded = false, problems = copyList(bad.errors) }
  end
  return out
end

-- ---------------------------------------------------------------------------
-- /codex tabs and /codex debug
-- ---------------------------------------------------------------------------

function A.report()
  local said = 0
  for _, t in ipairs(API.GetTabs()) do
    said = said + 1
    if t.loaded then
      ns.say("tab " .. t.title .. (t.version and (" " .. t.version) or "") .. (t.author and (" by " .. t.author) or "")
        .. (t.error and (": error - " .. t.error) or ""))
    else
      ns.say("tab " .. t.title .. " was not loaded: " .. table.concat(t.problems, "; "))
    end
    if t.loaded then for _, w in ipairs(t.problems) do ns.say("  " .. w) end end
  end
  for _, p in ipairs(API.GetJourneyParts()) do
    said = said + 1
    if p.loaded then
      ns.say("journey " .. p.what .. " " .. p.title .. (p.error and (": error - " .. p.error) or ""))
      for _, w in ipairs(p.problems) do ns.say("  " .. w) end
    else
      ns.say("journey " .. p.what .. " " .. p.title .. " was not loaded: " .. table.concat(p.problems, "; "))
    end
  end
  if said == 0 then ns.say("no other addon has added a tab or Journey entries. ADDON_API.md explains how.") end
end

function A.debugLines()
  return { "add-on tabs: " .. #tabOrder .. " loaded, " .. #refusedTabs .. " refused; journey sources: "
    .. #JOURNEY.sourceOrder .. ", pages: " .. #(JOURNEY.pageOrder or {}) .. ", refused: " .. #JOURNEY.refused
    .. ", waiting entries: " .. #JOURNEY.pending }
end
