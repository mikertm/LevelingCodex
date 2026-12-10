-- The hitch recorder: /codex perf starts it, /codex perf again stops it and shows a report in the
-- copy box. It reads the game's own always-on add-on profiler (C_AddOnProfiler, Forever 1.60.1+:
-- every add-on's time in the last frame and its count of frames over 5/10/50/100 ms), so a hitch
-- is pinned on whichever add-on (or the game itself) took the time. Off, it costs nothing: its
-- frame has no OnUpdate until you start it.
local _, ns = ...
local P = {}
ns.perf = P

P.HITCH_MS = 40       -- a frame at least this long is a hitch
P.SETTLE = 2          -- seconds after starting before hitches count (starting reads every add-on's memory)
P.MAX_SECONDS = 3600  -- stops by itself after an hour
P.KEEP = 200          -- hitch rows kept
P.TOP = 4             -- add-ons named per hitch

local METRIC = { last = 3, peak = 4, over5 = 6, over10 = 7, over50 = 8, over100 = 9 }
local function metric(key)
  local E = type(Enum) == "table" and Enum.AddOnProfilerMetric
  local names = { last = "LastTime", peak = "PeakTime", over5 = "CountTimeOver5Ms", over10 = "CountTimeOver10Ms",
    over50 = "CountTimeOver50Ms", over100 = "CountTimeOver100Ms" }
  return type(E) == "table" and E[names[key]] or METRIC[key]
end

local function num(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return type(v) == "number" and v or nil
end

-- The profiler, or nil on a client without it.
local function profiler()
  local C = C_AddOnProfiler
  return type(C) == "table" and type(C.GetAddOnMetric) == "function" and C or nil
end
function P.available() return profiler() ~= nil end

local function addonMetric(name, key)
  local C = profiler()
  if not C then return end
  local ok, v = pcall(C.GetAddOnMetric, name, metric(key))
  return ok and num(v) or nil
end
local function appMetric(key)
  local C = profiler()
  if not (C and type(C.GetApplicationMetric) == "function") then return end
  local ok, v = pcall(C.GetApplicationMetric, metric(key))
  return ok and num(v) or nil
end

-- Every loaded add-on's folder name.
local function loadedAddons()
  local A = type(C_AddOns) == "table" and C_AddOns or {}
  local count = A.GetNumAddOns or GetNumAddOns
  local info = A.GetAddOnInfo or GetAddOnInfo
  local loaded = A.IsAddOnLoaded or IsAddOnLoaded
  local list = {}
  if type(count) ~= "function" or type(info) ~= "function" then return list end
  local ok, n = pcall(count)
  for i = 1, (ok and tonumber(n) or 0) do
    local iok, name = pcall(info, i)
    local lok, on = pcall(loaded, i)
    if iok and type(name) == "string" and (type(loaded) ~= "function" or (lok and on)) then list[#list + 1] = name end
  end
  return list
end

local function heapKB()
  local ok, kb = pcall(collectgarbage, "count")
  return ok and tonumber(kb) or nil
end

-- Codex add-ons' memory (KB) by folder; reading it walks the heap, so only at start and stop.
local function codexMemory(names)
  local out = {}
  if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then return out end
  pcall(UpdateAddOnMemoryUsage)
  for _, name in ipairs(names) do
    local ok, kb = pcall(GetAddOnMemoryUsage, name)
    if ok and num(kb) then out[name] = kb end
  end
  return out
end

local function isCodex(name) return name:find("^LevelingCodex") ~= nil end
local function short(name)
  local feature = name:match("^LevelingCodex_(.+)$")
  return feature and ("Codex " .. feature) or (name == "LevelingCodex" and "Codex core" or name)
end

local rec
local frame = CreateFrame("Frame", "LevelingCodexPerf", UIParent)
frame:Hide()

local function now() return tonumber(GetTime and GetTime()) or 0 end

-- One hitch: which add-ons the profiler says took the time in that frame.
-- The Codex timers that ran since the last frame's look (P.timed files them by GetTime()), so a
-- hitch says whether Codex timers took its time or something else did (events, a garbage collection).
local function frameTimers(t, key, keep, least)
  local by, total, list = {}, 0, {}
  local src = rec[key or "ftBy"]
  for at, b in pairs(src) do
    if at >= (rec.lastUpd or 0) then
      for label, ms in pairs(b) do by[label] = (by[label] or 0) + ms; total = total + ms end
    end
    if at < t then src[at] = nil end
  end
  for label, ms in pairs(by) do if ms >= (least or 1) then list[#list + 1] = { label, ms } end end
  table.sort(list, function(a, b) return a[2] > b[2] end)
  for i = (keep or 2) + 1, #list do list[i] = nil end
  return total, list
end

local function noteHitch(ms, heapChange, timerMs, timerTop, eventMs, eventTop)
  local top, addonsMs = {}, 0
  for _, name in ipairs(rec.addons) do
    local v = addonMetric(name, "last")
    if v and v > 0 then
      addonsMs = addonsMs + v
      top[#top + 1] = { name, v }
      local h = rec.hitchBy[name] or { ms = 0, n = 0 }
      h.ms, h.n = h.ms + v, h.n + (v >= 5 and 1 or 0)
      rec.hitchBy[name] = h
    end
  end
  table.sort(top, function(a, b) return a[2] > b[2] end)
  for i = P.TOP + 1, #top do top[i] = nil end
  local row = { t = now() - rec.at, ms = ms, addons = addonsMs, top = top, heap = heapChange,
    combat = InCombatLockdown and InCombatLockdown() and true or nil, app = appMetric("last"),
    timerMs = timerMs, timerTop = timerTop, eventMs = eventMs, eventTop = eventTop }
  if #rec.hitches >= P.KEEP then table.remove(rec.hitches, 1) end
  rec.hitches[#rec.hitches + 1] = row
end

local BY_KEYS = { "ftBy", "evBy" }
local function onUpdate(_, elapsed)
  local ms = (tonumber(elapsed) or 0) * 1000
  rec.frames, rec.sum = rec.frames + 1, rec.sum + ms
  local heap = heapKB()
  local change = heap and rec.heap and heap - rec.heap
  if change and change > 0 then rec.made = rec.made + change end
  rec.heap = heap or rec.heap
  local t = now()
  local since = t - rec.at
  local hitch = since >= P.SETTLE and ms >= P.HITCH_MS
  local timerMs, timerTop, eventMs, eventTop
  if hitch then
    timerMs, timerTop = frameTimers(t)
    eventMs, eventTop = frameTimers(t, "evBy", 4, 0.5)
  else
    for _, key in ipairs(BY_KEYS) do
      local by = rec[key]
      if next(by) then for at in pairs(by) do if at < t then by[at] = nil end end end
    end
  end
  rec.lastUpd = t
  if since < P.SETTLE then return end
  if ms > rec.worst then rec.worst = ms end
  if hitch then
    rec.hitchN = rec.hitchN + 1
    noteHitch(ms, change, timerMs, timerTop, eventMs, eventTop)
  end
  if since > P.MAX_SECONDS then P.stop(true) end
end

local function counts(name)
  local c = {}
  for _, k in ipairs({ "over5", "over10", "over50", "over100" }) do c[k] = addonMetric(name, k) or 0 end
  return c
end

-- Codex timers (ns.every / ns.after callbacks) while recording: Theme.lua's timers call P.timed.
P.timers = {}
-- depth: the stack level of the code that set the timer up, counted from this function.
function P.label(depth)
  if type(debugstack) ~= "function" then return "timer" end
  local ok, stack = pcall(debugstack, (depth or 3) + 1, 1, 0) -- pcall is a level of its own
  local file, line = tostring(ok and stack or ""):match("([%w_]+%.lua)[\"%]]*:(%d+)")
  return file and (file .. ":" .. line) or "timer"
end
-- Times fn into the totals `into` (P.timers or P.events) and this frame's list `byKey` of rec,
-- with the garbage it made (the heap's growth while it ran; a garbage collection inside reads as 0).
local function measure(into, byKey, label, fn, ...)
  local clock = debugprofilestop
  if not (rec and type(clock) == "function") then return fn(...) end
  local kb0 = heapKB()
  local t0 = clock()
  fn(...)
  local dt = clock() - t0
  local kb1 = heapKB()
  local made = (kb0 and kb1 and kb1 > kb0) and (kb1 - kb0) or 0
  local s = into[label]
  if not s then s = { ms = 0, n = 0, max = 0, kb = 0 }; into[label] = s end
  s.ms, s.n, s.kb = s.ms + dt, s.n + 1, s.kb + made
  if dt > s.max then s.max = dt end
  if rec then
    local at = now()
    local by = rec[byKey]
    local b = by[at]
    if not b then b = {}; by[at] = b end
    b[label] = (b[label] or 0) + dt
  end
end
function P.timed(label, fn, ...) return measure(P.timers, "ftBy", label, fn, ...) end
function P.timedEventForTest(label, fn, ...) return measure(P.events, "evBy", label, fn, ...) end
-- Other Codex callbacks the game runs (tooltip hooks): timed like events while recording.
function ns.perfRun(label, fn, ...)
  if not rec then return fn(...) end
  return measure(P.events, "evBy", label, fn, ...)
end

-- Codex event frames (ns.perfWatch(frame, "File.lua") before each OnEvent script is set): while
-- recording, each frame's OnEvent runs timed as "File.lua EVENT", so a hitch row names the Codex
-- events in that frame and how long each took (the profiler blames much of it on the core).
P.events = {}
P.watched = {}
function P.watch(f, label)
  if f then P.watched[#P.watched + 1] = { f = f, label = label } end
end
ns.perfWatch = P.watch
local function wrapEvents()
  for _, w in ipairs(P.watched) do
    local orig = w.f.GetScript and w.f:GetScript("OnEvent")
    if orig and orig ~= w.wrap then
      w.orig = orig
      local label = w.label
      w.wrap = function(self, event, ...)
        if not rec then return orig(self, event, ...) end
        return measure(P.events, "evBy", label .. " " .. tostring(event), orig, self, event, ...)
      end
      w.f:SetScript("OnEvent", w.wrap)
    end
  end
end
local function unwrapEvents()
  for _, w in ipairs(P.watched) do
    if w.wrap and w.f:GetScript("OnEvent") == w.wrap then w.f:SetScript("OnEvent", w.orig) end
    w.wrap, w.orig = nil, nil
  end
end
function P.on() return rec ~= nil end

-- The auction house's background work (Auction.lua): warm-up runs and slices, tasks left out while
-- sniping, prices filed, sniper readings that only moved a time.
function P.auctionCounts()
  local A = ns.auction
  local w = A and A.warmStats or {}
  return { runs = w.runs or 0, slices = w.slices or 0, dropped = w.dropped or 0,
    filed = A and A.version or 0, same = A and A.snipeSame or 0 }
end
function P.start()
  if rec then return end
  local addons = loadedAddons()
  local codex = {}
  for _, name in ipairs(addons) do if isCodex(name) then codex[#codex + 1] = name end end
  if #codex == 0 then codex = { "LevelingCodex" } end
  rec = { at = now(), frames = 0, sum = 0, worst = 0, hitchN = 0, hitches = {}, hitchBy = {}, made = 0,
    addons = addons, codex = codex, ftBy = {}, evBy = {}, heap = heapKB(), startHeap = heapKB(), base = {}, memStart = codexMemory(codex),
    appBase = { over50 = appMetric("over50"), over100 = appMetric("over100") }, wall = time and time() }
  for _, name in ipairs(addons) do rec.base[name] = counts(name) end
  rec.auction = P.auctionCounts()
  P.timers, P.events = {}, {}
  wrapEvents()
  frame:SetScript("OnUpdate", onUpdate)
  frame:Show()
  ns.say("recording hitches. Play as usual where it hitches (10-15 minutes), then type /codex perf again for the report."
    .. (P.available() and "" or " This client has no add-on profiler, so the report can only time frames."))
end

local function mm(seconds)
  seconds = math.floor(seconds + 0.5)
  return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

function P.report(r)
  r = r or rec
  if not r then return { "no recording yet: type /codex perf to start one." } end
  local out = {}
  local secs = math.max(0.01, now() - r.at)
  local fps = r.frames > 0 and r.frames / (r.sum / 1000) or 0
  local version = ns.try and select(2, ns.try(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata, "LevelingCodex", "Version"))
  out[#out + 1] = "Leveling Codex hitch report (" .. tostring(version or "?") .. ")"
  out[#out + 1] = string.format("Recorded %s, %d frames, %.0f fps on average, worst frame %.0f ms, %d hitches (frames of %d ms or more).",
    mm(secs), r.frames, fps, r.worst, r.hitchN, P.HITCH_MS)
  if not P.available() then out[#out + 1] = "No add-on profiler on this client: hitches below can't name an add-on." end
  -- frames over 10/50/100 ms per add-on while recording, from the game's counters
  local rows = {}
  for _, name in ipairs(r.addons) do
    local c, b = counts(name), r.base[name] or {}
    local d = { name = name }
    for k, v in pairs(c) do d[k] = v - (b[k] or 0) end
    d.peak = addonMetric(name, "peak") or 0
    if d.over10 > 0 or d.over5 > 0 or isCodex(name) then rows[#rows + 1] = d end
  end
  table.sort(rows, function(a, b)
    if a.over50 ~= b.over50 then return a.over50 > b.over50 end
    if a.over10 ~= b.over10 then return a.over10 > b.over10 end
    return a.over5 > b.over5
  end)
  out[#out + 1] = ""
  out[#out + 1] = "FRAMES EACH ADD-ON TOOK TOO LONG (over 5 / 10 / 50 / 100 ms while recording; longest since login):"
  for i = 1, math.min(14, #rows) do
    local d = rows[i]
    out[#out + 1] = string.format("  %s: %d / %d / %d / %d; longest %.0f ms", short(d.name), d.over5, d.over10, d.over50, d.over100, d.peak)
  end
  if #rows == 0 then out[#out + 1] = "  none" end
  -- add-on time inside the hitch frames
  local by = {}
  for name, h in pairs(r.hitchBy) do by[#by + 1] = { name, h.ms, h.n } end
  table.sort(by, function(a, b) return a[2] > b[2] end)
  out[#out + 1] = ""
  out[#out + 1] = "TIME IN THE HITCH FRAMES BY ADD-ON (total ms, hitches it took 5 ms+ of):"
  for i = 1, math.min(8, #by) do out[#out + 1] = string.format("  %s: %.0f ms, %d", short(by[i][1]), by[i][2], by[i][3]) end
  if #by == 0 then out[#out + 1] = "  none" end
  -- memory
  local made = r.made / 1024
  out[#out + 1] = ""
  out[#out + 1] = string.format("ADD-ON MEMORY: all add-ons made about %.0f KB of garbage a second (%.1f MB in all); heap %.0f MB at start, %.0f MB now.",
    r.made / secs, made, (r.startHeap or 0) / 1024, (heapKB() or 0) / 1024)
  local mem = codexMemory(r.codex)
  local bits = {}
  for _, name in ipairs(r.codex) do
    if mem[name] then
      local grew = mem[name] - (r.memStart[name] or mem[name])
      bits[#bits + 1] = string.format("%s %.1f MB (%+.0f KB)", short(name), mem[name] / 1024, grew)
    end
  end
  if #bits > 0 then out[#out + 1] = "  Codex: " .. table.concat(bits, ", ") end
  -- the Codex's own timers
  local timers = {}
  for label, s in pairs(P.timers) do timers[#timers + 1] = { label, s } end
  table.sort(timers, function(a, b) return a[2].ms > b[2].ms end)
  if #timers > 0 then
    out[#out + 1] = ""
    out[#out + 1] = "CODEX TIMERS (total ms, runs, longest ms, KB of garbage):"
    for i = 1, math.min(10, #timers) do
      local s = timers[i][2]
      out[#out + 1] = string.format("  %s: %.0f, %d, %.1f, %.0f", timers[i][1], s.ms, s.n, s.max, s.kb or 0)
    end
  end
  local evs = {}
  for label, s in pairs(r.events or P.events) do evs[#evs + 1] = { label, s } end
  table.sort(evs, function(a, b) return a[2].ms > b[2].ms end)
  if #evs > 0 then
    out[#out + 1] = ""
    out[#out + 1] = "CODEX EVENTS AND TOOLTIPS (total ms, runs, longest ms, KB of garbage; while recording the game may count these as the core's):"
    for i = 1, math.min(12, #evs) do
      local s = evs[i][2]
      out[#out + 1] = string.format("  %s: %.0f, %d, %.1f, %.0f", evs[i][1], s.ms, s.n, s.max, s.kb)
    end
    local kb = {}
    for _, e in ipairs(evs) do if e[2].kb >= 256 then kb[#kb + 1] = e end end
    table.sort(kb, function(a, b) return a[2].kb > b[2].kb end)
    if #kb > 0 then
      local bits = {}
      for i = 1, math.min(5, #kb) do bits[#bits + 1] = string.format("%s %.0f KB", kb[i][1], kb[i][2].kb) end
      out[#out + 1] = "  Most garbage: " .. table.concat(bits, ", ")
    end
  end
  if r.auction then
    local a0, a1 = r.auction, r.auctionEnd or P.auctionCounts()
    out[#out + 1] = string.format("  Auction background: warm-up %d runs, %d slices, %d left out while sniping; %d prices filed, %d unchanged sniper readings.",
      a1.runs - a0.runs, a1.slices - a0.slices, a1.dropped - a0.dropped, a1.filed - a0.filed, a1.same - a0.same)
  end
  -- the hitches themselves, newest last
  out[#out + 1] = ""
  out[#out + 1] = "HITCHES (time into the recording, frame ms, add-on ms, who):"
  local first = math.max(1, #r.hitches - 24)
  for i = first, #r.hitches do
    local h = r.hitches[i]
    local who = {}
    for _, t in ipairs(h.top) do who[#who + 1] = string.format("%s %.0f", short(t[1]), t[2]) end
    local tm = ""
    if h.timerMs and h.timerMs >= 1 then
      local bits = {}
      for _, x in ipairs(h.timerTop or {}) do bits[#bits + 1] = string.format("%s %.0f", x[1], x[2]) end
      tm = string.format("; Codex timers %.0f ms%s", h.timerMs, #bits > 0 and (" (" .. table.concat(bits, ", ") .. ")") or "")
    end
    if h.eventMs and h.eventMs >= 0.5 then
      local bits = {}
      for _, x in ipairs(h.eventTop or {}) do bits[#bits + 1] = string.format("%s %.0f", x[1], x[2]) end
      tm = tm .. string.format("; Codex events %.0f ms%s", h.eventMs, #bits > 0 and (" (" .. table.concat(bits, ", ") .. ")") or "")
    end
    out[#out + 1] = string.format("  +%s %.0f ms, add-ons %.0f ms%s%s%s%s", mm(h.t), h.ms, h.addons,
      #who > 0 and (": " .. table.concat(who, ", ")) or ": none (the game itself)", tm,
      h.combat and ", in combat" or "",
      (h.heap and h.heap < -1024) and string.format(", %.1f MB freed (garbage collection)", -h.heap / 1024) or "")
  end
  if #r.hitches == 0 then out[#out + 1] = "  none" end
  return out
end

function P.stop(auto)
  if not rec then return end
  frame:SetScript("OnUpdate", nil)
  frame:Hide()
  unwrapEvents()
  rec.auctionEnd = P.auctionCounts()
  rec.events = P.events
  local lines = P.report(rec)
  P.last = rec
  rec = nil
  local text = table.concat(lines, "\n")
  ns.say((auto and "the hitch recorder stopped after an hour. " or "") .. lines[2])
  if ns.showMacroCopy then
    ns.showMacroCopy({ name = "hitch report", body = text, recording = true, copyTitle = "Copy this hitch report" })
  end
  return lines
end

-- /codex perf [start|stop|report]
function P.slash(rest)
  rest = (rest or ""):lower()
  if rest == "report" then
    local lines = P.report(rec or P.last)
    if ns.showMacroCopy then
      ns.showMacroCopy({ name = "hitch report", body = table.concat(lines, "\n"), recording = true, copyTitle = "Copy this hitch report" })
    end
  elseif rest == "stop" or (rest == "" and rec) then
    P.stop()
  else
    P.start()
  end
end
