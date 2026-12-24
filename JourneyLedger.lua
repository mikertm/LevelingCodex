-- JourneyLedger.lua: then and now, and your story to share (J.ledger, Ld; after JourneyArmoury.lua).
--   journey.snaps[level] = { t, l, g (copper), il (average item level), k, q, d (Stats' kills, quests, deaths),
--                            yd (yards walked), lands, s (seconds on the road, Stats' levels), n (moments) }:
--                            taken Ld.SNAP_DELAY seconds after PLAYER_LEVEL_UP, for arriving at that level
--   journey.snapFirst    = the same, taken the first time this file sees the journal (where "then" starts)
-- A chapter's left sheet gets THE LEDGER (what the level changed: purse, gear, foes, quests, falls, miles) and
-- Copy this chapter; the contents get SHARE YOUR STORY with Copy my story (plain text in the copy box: the
-- preface, then every chapter's opening, prose, ledger and highlights). The Then and Now page (after Arms)
-- sets the start of the journal against today, every tenth level, and the purse and gear by level.
-- Chapters say when a level made you much richer, poorer or better armed. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Ld = {}
J.ledger = Ld

Ld.SNAP_DELAY = 3
Ld.STORY_HIGHLIGHTS = 5   -- moments per chapter in the whole story
Ld.CHAPTER_MOMENTS = 80   -- moments in one copied chapter
Ld.RICHER = 10000         -- a chapter that adds a gold or more (and half again) is told
Ld.GEAR_JUMP = 5          -- item levels gained in a chapter worth a sentence

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function level() return J.level and J.level() or 1 end
local function journal()
  local j = J.data()
  if type(j.snaps) ~= "table" then j.snaps = {} end
  return j
end
local function money(c)
  return ns.money and ns.money(c) or (tostring(c) .. "c")
end
local function signed(c)
  c = n0(c)
  return (c < 0 and "-" or "+") .. money(math.abs(c))
end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end
local function roman(n) return J.roman and J.roman(n) or tostring(n) end
local function duration(s)
  local D = J.draw
  if D and D.duration then return D.duration(s) end
  return math.floor(n0(s) / 60) .. " min"
end
local function miles(yd) return (string.format("%.1f", n0(yd) / 1760):gsub("%.0$", "")) end

----------------------------------------------------------------------------
-- Snapshots
----------------------------------------------------------------------------
local function stats()
  local st = ns.stats and select(2, ns.stats.data())
  if ns.settingsLost or not st then st = ns.stats and (ns.stats.data()) end
  return type(st) == "table" and st or nil
end

function Ld.snap()
  local j = J.data()
  local st = stats()
  local t = st and type(st.totals) == "table" and st.totals or {}
  local secs = 0
  for _, rec in pairs(st and type(st.levels) == "table" and st.levels or {}) do
    if type(rec) == "table" then secs = secs + n0(rec.seconds) end
  end
  return { t = now(), l = level(), g = n0(try(GetMoney)), il = J.arms and J.arms.averageLevel() or nil,
    k = n0(t.kills), q = n0(t.quests), d = n0(t.deaths), yd = math.floor(n0(j.walked)),
    lands = J.landCount and J.landCount(j) or 0, s = secs, n = #(j.events or {}) }
end

function Ld.levelUp(newLevel)
  local l = tonumber(newLevel)
  if not l then return end
  local j = journal()
  local s = Ld.snap()
  s.l = l
  j.snaps[l] = s
end

function Ld.first()
  local j = journal()
  if type(j.snapFirst) ~= "table" then j.snapFirst = Ld.snap() end
  if not j.snaps[j.snapFirst.l] then
    local copy = {}
    for k, v in pairs(j.snapFirst) do copy[k] = v end
    copy.from = true
    j.snaps[j.snapFirst.l] = copy
  end
  return j.snapFirst
end

-- What a level changed: from its snapshot to the next one (or now, on your level).
function Ld.change(l)
  local j = journal()
  local a = j.snaps[l]
  if type(a) ~= "table" then return nil end
  local b
  if l == level() then b = Ld.snap() else b = j.snaps[l + 1] end
  if type(b) ~= "table" then return nil end
  return { a = a, b = b, g = n0(b.g) - n0(a.g), il0 = a.il, il1 = b.il, k = n0(b.k) - n0(a.k), q = n0(b.q) - n0(a.q),
    d = n0(b.d) - n0(a.d), yd = n0(b.yd) - n0(a.yd), from = a.from, current = l == level() }
end

----------------------------------------------------------------------------
-- The chapter's ledger
----------------------------------------------------------------------------
local function ledgerRows(ch)
  local rows = {}
  rows[#rows + 1] = { "Purse", money(ch.a.g) .. " to " .. money(ch.b.g), signed(ch.g),
    ch.g > 0 and "up" or ch.g < 0 and "down" or nil }
  if ch.il0 and ch.il1 then
    local up = ch.il1 - ch.il0
    rows[#rows + 1] = { "Gear", "item level " .. ch.il0 .. " to " .. ch.il1, up ~= 0 and ((up > 0 and "+" or "") .. up) or "",
      up > 0 and "up" or up < 0 and "down" or nil }
  end
  rows[#rows + 1] = { "Foes felled", tostring(math.max(0, ch.k)), "" }
  rows[#rows + 1] = { "Quests done", tostring(math.max(0, ch.q)), "" }
  rows[#rows + 1] = { "Falls", tostring(math.max(0, ch.d)), "", ch.d > 0 and "down" or nil }
  if ch.yd > 0 then rows[#rows + 1] = { "Miles walked", miles(ch.yd), "" } end
  return rows
end

local UP, DOWN = { 0.1, 0.42, 0.08, 1 }, { 0.55, 0.1, 0.06, 1 }
local function tone(C, key)
  if key == "up" then return C.book and UP or C.good or UP end
  if key == "down" then return C.book and DOWN or C.bad or DOWN end
  return C.ink or C.light
end

local function copyStory(only)
  local ok, text = pcall(Ld.storyText, only)
  if not ok then text = "The story could not be written out: " .. plain(text) end
  ns.showMacroCopy({ copyTitle = only and ("Chapter " .. roman(only)) or "Your story", body = text,
    help = "Press Ctrl+C to copy, then paste it anywhere: a guild post, a forum, a text file. It is plain text." })
end
Ld.copyStory = copyStory

local function chapterLedger(CV, y, l, current)
  local U, C, W = CV.U, CV.C, CV.W
  local ch = Ld.change(l)
  if ch then
    y = y + U.sectionTitle("THE LEDGER", y, current and "so far" or (ch.from and "from where the journal began" or ("level " .. l .. " to " .. (l + 1))))
    for _, r in ipairs(ledgerRows(ch)) do
      U.T(r[1], 10, y, 110, "small", C.inkSoft)
      U.T(r[2], 120, y, W - 200, "small", C.ink)
      if r[3] ~= "" then U.T(r[3], W - 90, y, 80, "small", tone(C, r[4]), "RIGHT") end
      y = y + 18
    end
    y = y + 6
  end
  local b = U.btn("Copy this chapter", 10, y, 160, function() copyStory(l) end, false,
    "This chapter as plain text: its opening, the prose, the ledger and every moment.")
  if b then b.codexLabel = "Copy this chapter" end
  return y + 34
end
J.chapterSections[#J.chapterSections + 1] = chapterLedger

local function shareCard(CV, y)
  local U, C, W = CV.U, CV.C, CV.W
  local top = y
  y = y + 12
  U.T("SHARE YOUR STORY", 14, y, W - 28, "label", C.inkSoft)
  y = y + 18
  y = y + U.T("Copy the whole book as plain text: the story so far, then every chapter with its prose, its ledger and its "
    .. "best moments. Paste it for your guild, a forum or your own keeping.", 14, y, W - 28, "small", C.inkSoft) + 8
  local b = U.btn("Copy my story", 14, y, 160, function() copyStory(nil) end, false, "Open the whole story in the copy box.")
  if b then b.codexLabel = "Copy my story" end
  y = y + 34
  if J.draw and J.draw.page then J.draw.page(U, C, 0, top, W, y - top) end
  return y + 12
end
J.contentsSections[#J.contentsSections + 1] = shareCard

----------------------------------------------------------------------------
-- The story as plain text
----------------------------------------------------------------------------
local function byLevel(j)
  local out, levels = {}, {}
  for _, e in ipairs(j.events or {}) do
    local l = tonumber(e.l)
    if l then
      if not out[l] then out[l] = {}; levels[#levels + 1] = l end
      table.insert(out[l], e)
    end
  end
  table.sort(levels)
  return out, levels
end

local function best(list, n)
  local H = J.HIGHLIGHT or {}
  local pick = {}
  for i, e in ipairs(list) do
    local w = H[e.k] or 1
    if e.k == "upgrade" and (n0(e.iq) >= 3 or e.fw) then w = 6 end
    pick[#pick + 1] = { e = e, w = w, i = i }
  end
  table.sort(pick, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.i < b.i end)
  local chosen = {}
  for i = 1, math.min(n, #pick) do chosen[#chosen + 1] = pick[i] end
  table.sort(chosen, function(a, b) return a.i < b.i end)
  local out = {}
  for _, p in ipairs(chosen) do out[#out + 1] = p.e end
  return out
end

local function landOf(events, opening)
  if opening and opening.m and J.landOf then
    local z = J.landOf(opening.m)
    if z then return z end
  end
  local count, top, topN = {}, nil, 0
  for _, e in ipairs(events) do
    local z = e.m and J.landOf and J.landOf(e.m)
    if z then
      count[z] = (count[z] or 0) + 1
      if count[z] > topN then top, topN = z, count[z] end
    end
  end
  return top
end

function Ld.storyText(only)
  local j = J.data()
  local Vo = J.voice
  local out = {}
  local function add(s) out[#out + 1] = plain(s) end
  local lvl = level()
  local name = Vo and Vo.fullName and Vo.fullName() or plain(try(UnitName, "player") or "Adventurer")
  local race, class = plain((try(UnitRace, "player")) or ""), plain((try(UnitClass, "player")) or "")
  local epithet = Vo and Vo.epithet and Vo.epithet(j)
  local D = J.draw
  if not only then
    add("THE JOURNEY OF " .. name:upper())
    add("Level " .. lvl .. " " .. race .. (race ~= "" and " " or "") .. class .. (epithet and (", " .. plain(epithet)) or ""))
    add(plural(#(j.events or {}), "moment") .. " written.")
    add("")
    local pre = J.lore and J.lore.preface and J.lore.preface(j, { className = class, race = race })
    if type(pre) == "string" and pre ~= "" then
      add("THE STORY SO FAR")
      add(pre)
      add("")
    end
  end
  local groups, levels = byLevel(j)
  for _, l in ipairs(levels) do
    if not only or only == l then
      local events = groups[l]
      local opening, list = nil, {}
      for i = #events, 1, -1 do
        local e = events[i]
        if (e.k == "level" or e.k == "start") and not opening then opening = e end
      end
      for _, e in ipairs(events) do if e ~= opening then list[#list + 1] = e end end
      local land = landOf(events, opening)
      add("CHAPTER " .. roman(l) .. "  -  Level " .. l .. (land and ("  -  " .. land) or ""))
      local ctitle = J.chapterTitle and select(2, pcall(J.chapterTitle, l, events, l == lvl))
      if type(ctitle) == "string" and ctitle ~= "" then add(ctitle) end
      if D and D.dayOf and events[1] then
        local d1, d2 = D.dayOf(j, events[1].t), D.dayOf(j, events[#events].t)
        add(l == lvl and "The page being written now" or (d1 == d2 and ("Day " .. d1) or ("Days " .. d1 .. " to " .. d2)))
      end
      if opening and opening.s and opening.s ~= "" then add('"' .. opening.s .. '"') end
      local rec = ns.stats and ns.stats.levelRecord and ns.stats.levelRecord(l)
      local ok, prose = pcall(function() return J.lore and J.lore.chapterProse and J.lore.chapterProse(l, events, rec, l == lvl) end)
      if ok and type(prose) == "string" and prose ~= "" then add(""); add(prose) end
      local ch = Ld.change(l)
      if ch then
        local parts = { "purse " .. money(ch.a.g) .. " to " .. money(ch.b.g) }
        if ch.il0 and ch.il1 and ch.il0 ~= ch.il1 then parts[#parts + 1] = "item level " .. ch.il0 .. " to " .. ch.il1 end
        if ch.k > 0 then parts[#parts + 1] = plural(ch.k, "foe") .. " felled" end
        if ch.q > 0 then parts[#parts + 1] = plural(ch.q, "quest") end
        if ch.d > 0 then parts[#parts + 1] = plural(ch.d, "fall") end
        if ch.yd >= 176 then parts[#parts + 1] = miles(ch.yd) .. " miles on foot" end
        add("")
        add("The ledger: " .. table.concat(parts, ", ") .. ".")
      end
      local shown = only and list or best(list, Ld.STORY_HIGHLIGHTS)
      if #shown > 0 then
        add("")
        add(only and "What happened:" or "Highlights:")
        for i, e in ipairs(shown) do
          if only and i > Ld.CHAPTER_MOMENTS then
            add("... and " .. (#shown - Ld.CHAPTER_MOMENTS) .. " more moments.")
            break
          end
          add("- " .. plain(e.s) .. (e.d and e.d ~= "" and (" (" .. plain(e.d) .. ")") or ""))
        end
        if not only and #list > #shown then add("... and " .. plural(#list - #shown, "more moment") .. " in the book.") end
      end
      add("")
    end
  end
  if #levels == 0 then add("The first page is still blank.") end
  add(only and ("From the journey of " .. name .. ", kept by the Leveling Codex.") or "Kept by the Leveling Codex.")
  return table.concat(out, "\n")
end

----------------------------------------------------------------------------
-- Then and Now
----------------------------------------------------------------------------
local THEN_NOW = {
  chronicle = { "%name% began this record at level %l0% with %g0% to their name. It now stands at level %l1%, with %g1%, %k% felled and %q% done along the way.",
    "When the journal opened, %name% was level %l0% and carried %g0%. Today: level %l1%, %g1%, and %mi% walked between the two.",
    "From level %l0% to level %l1%: the record shows %q%, %k% felled and %mi% of road." },
  fireside = { "Remember when you were level %l0% with %g0% in your pocket? Look at you now: level %l1%, %g1%, and %k% fewer in the world.",
    "You started this book at level %l0%. Level %l1% now, %q% later. Not bad at all.",
    "Level %l0% then, level %l1% now. Somewhere in between you walked %mi% and saw %lands%. Put the kettle on." },
  bard = { "Once a traveller of level %l0% with %g0% to their name; now level %l1%, %g1% in the purse and %k% behind.",
    "Sing of the road from level %l0% to %l1%: %q%, %mi%, %lands%.",
    "The song began at level %l0%. It stands now at %l1%, and it is not finished." },
}
Ld.THEN_NOW = THEN_NOW
-- the journal opened on this level: nothing to compare yet
local THEN_NOW_FRESH = {
  chronicle = { "The journal opened at level %l1%. The comparison begins with your next level." },
  fireside = { "This book's only just started at level %l1%. Gain a level and you'll see how far you've come." },
  bard = { "The song began at level %l1%; its second verse waits for the next level." },
}
Ld.THEN_NOW_FRESH = THEN_NOW_FRESH

local ROWS = {
  { "Level", function(s) return tostring(n0(s.l)) end },
  { "Purse", function(s) return money(s.g) end },
  { "Item level", function(s) return s.il and tostring(s.il) or "-" end },
  { "Foes felled", function(s) return tostring(n0(s.k)) end },
  { "Quests done", function(s) return tostring(n0(s.q)) end },
  { "Falls", function(s) return tostring(n0(s.d)) end },
  { "Miles walked", function(s) return miles(s.yd) end },
  { "Lands seen", function(s) return tostring(n0(s.lands)) end },
  { "On the road", function(s) return n0(s.s) > 0 and duration(s.s) or "-" end },
  { "Moments", function(s) return tostring(n0(s.n)) end },
}

local function bars(CV, y, title, sub, values, fmt, colour)
  local U, C, W = CV.U, CV.C, CV.W
  if #values < 2 then return y end
  y = y + U.sectionTitle(title, y, sub)
  local top = 0
  for _, v in ipairs(values) do top = math.max(top, n0(v[2])) end
  if top <= 0 then return y end
  local h, x0, w = 70, 10, W - 20
  local bw = math.max(2, math.floor(w / #values) - 2)
  local ink = C.ink or C.light
  local kit = C.book and ns.art.kit()
  if kit then -- a ruled page behind the bars: a faint line at every quarter
    for q = 0, 3 do U.rect(x0, y + math.floor(h * q / 4), w, 1, { ink[1], ink[2], ink[3], 0.12 }, "border") end
  end
  U.rect(x0, y + h, w, 1, { ink[1], ink[2], ink[3], 0.4 }, "border")
  for i, v in ipairs(values) do
    local bh = math.max(1, math.floor(h * n0(v[2]) / top))
    local bx = x0 + (i - 1) * (bw + 2)
    U.rect(bx, y + h - bh, bw, bh, colour, "border", 2)
    if kit and bw >= 5 then -- lit from the left, an inked edge on the right and a bright cap
      U.rect(bx, y + h - bh, 1, bh, { 1, 1, 1, 0.28 }, "border", 3)
      U.rect(bx + bw - 1, y + h - bh, 1, bh, { 0, 0, 0, 0.32 }, "border", 3)
      if bh >= 3 then U.rect(bx, y + h - bh, bw, 1, { 1, 1, 1, 0.42 }, "border", 4) end
    end
    U.hit(bx, y, bw + 2, h, "Level " .. v[1], fmt(v[2]), nil, title .. " level " .. v[1])
  end
  U.T("level " .. values[1][1], x0, y + h + 4, 80, "small", C.inkSoft)
  U.T("level " .. values[#values][1], x0 + w - 80, y + h + 4, 80, "small", C.inkSoft, "RIGHT")
  return y + h + 26
end

function Ld.page(V, y)
  local L, R = V.L, V.R
  local j = journal()
  local first = Ld.first()
  local cur = Ld.snap()
  -- left: then and now
  local LU, LC, LW = L.U, L.C, L.W
  local ly = y + LU.sectionTitle("HOW FAR YOU'VE COME", y, "from the day the journal opened")
  LU.T("THEN", 130, ly, 110, "label", LC.inkSoft, "RIGHT")
  LU.T("NOW", LW - 120, ly, 110, "label", LC.inkSoft, "RIGHT")
  ly = ly + 20
  local ink = LC.ink or LC.light
  for i, row in ipairs(ROWS) do
    if i % 2 == 1 then LU.rect(4, ly - 3, LW - 8, 20, { ink[1], ink[2], ink[3], 0.06 }, "border", 1) end
    LU.T(row[1], 10, ly, 120, "small", LC.inkSoft)
    LU.T(row[2](first), 130, ly, 110, "small", LC.ink, "RIGHT")
    LU.T(row[2](cur), LW - 120, ly, 110, "small", LC.ink, "RIGHT")
    ly = ly + 20
  end
  ly = ly + 10
  local Vo = J.voice
  if Vo and Vo.voiced then
    local mi = miles(math.max(0, n0(cur.yd) - n0(first.yd)))
    local vars = { name = (Vo.names and Vo.names()) or "The hero", l0 = tostring(n0(first.l)), l1 = tostring(n0(cur.l)),
      g0 = money(first.g), g1 = money(cur.g),
      k = plural(math.max(0, n0(cur.k) - n0(first.k)), "foe"), q = plural(math.max(0, n0(cur.q) - n0(first.q)), "quest"),
      mi = mi .. (mi == "1" and " mile" or " miles"), lands = plural(n0(cur.lands), "land") }
    local text = Vo.voiced(n0(first.l) == n0(cur.l) and THEN_NOW_FRESH or THEN_NOW, "thennow" .. n0(cur.l), vars)
    text = text:gsub("^%l", string.upper)
    local init = J.draw and J.draw.initialed
    if init then ly = ly + init(LU, LC, text, 0, ly, LW, "body", LC.ink) + 10
    else ly = ly + LU.T(text, 0, ly, LW, "body", LC.ink) + 10 end
  end
  -- right: every tenth level, then the purse and the gear by level
  local RU, RC, RW = R.U, R.C, R.W
  local levels = {}
  for l in pairs(j.snaps) do if tonumber(l) then levels[#levels + 1] = tonumber(l) end end
  table.sort(levels)
  local ry = y + RU.sectionTitle("AT EACH MILESTONE", y, #levels > 0 and plural(#levels, "level") .. " recorded" or nil)
  local marks = {}
  for _, l in ipairs(levels) do
    if l == levels[1] or l % 10 == 0 then marks[#marks + 1] = l end
  end
  if #marks == 0 then
    ry = ry + RU.T("Each level you reach from now on is set down here: your purse, your gear and the road behind you.", 10, ry,
      RW - 20, "small", RC.inkSoft) + 10
  else
    RU.T("LEVEL", 10, ry, 60, "label", RC.inkSoft)
    RU.T("DAY", 70, ry, 50, "label", RC.inkSoft)
    RU.T("PURSE", 120, ry, 130, "label", RC.inkSoft)
    RU.T("GEAR", RW - 70, ry, 60, "label", RC.inkSoft, "RIGHT")
    ry = ry + 18
    local D = J.draw
    for _, l in ipairs(marks) do
      local s = j.snaps[l]
      RU.T(tostring(l), 10, ry, 60, "small", RC.ink)
      RU.T(D and D.dayOf and tostring(D.dayOf(j, s.t)) or "", 70, ry, 50, "small", RC.ink)
      RU.T(money(s.g), 120, ry, 140, "small", RC.ink)
      RU.T(s.il and ("ilvl " .. s.il) or "-", RW - 70, ry, 60, "small", RC.ink, "RIGHT")
      ry = ry + 18
    end
    ry = ry + 8
  end
  local purse, gear = {}, {}
  for _, l in ipairs(levels) do
    local s = j.snaps[l]
    purse[#purse + 1] = { l, n0(s.g) }
    if s.il then gear[#gear + 1] = { l, s.il } end
  end
  ry = bars(R, ry, "THE PURSE BY LEVEL", "on the day you reached it", purse, money, { 0.72, 0.55, 0.12, 0.9 })
  ry = bars(R, ry, "GEAR BY LEVEL", "average item level", gear, function(v) return "item level " .. v end, { 0.2, 0.4, 0.62, 0.9 })
  return ly, ry
end
J.addPage("Then and Now", "Where you began and where you stand: your purse, your gear and your road, level by level.", Ld.page, "Arms")

----------------------------------------------------------------------------
-- Chapters: a level that made you richer, poorer or better armed
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    ldRicher = {
      chronicle = { "The purse grew by %gain% in this chapter.", "%name% came out of this level %gain% the richer." },
      fireside = { "And you made %gain% this level. Spend it wisely. Or don't.", "Your purse got %gain% heavier. Nice work." },
      bard = { "Coin rang into the purse: %gain% richer by the chapter's end.", "Gold followed the hero: %gain% in this verse." } },
    ldPoorer = {
      chronicle = { "This chapter cost %name% %loss%.", "The purse was lighter by %loss% at the chapter's end." },
      fireside = { "You spent %loss% more than you made this level. Training, repairs, a nice hat?", "Your purse lost %loss%. It happens." },
      bard = { "Coin flowed out like water: %loss% spent in this verse.", "The purse grew thin by %loss%, as purses do." } },
    ldGear = {
      chronicle = { "Arms and armour improved markedly, from item level %from% to %to%.", "%name%'s gear rose from item level %from% to %to%." },
      fireside = { "Your kit got a lot better this level: item level %from% to %to%.", "New gear everywhere: item level %from% up to %to%. Looking sharp." },
      bard = { "Steel and leather were renewed: item level %from% became %to%.", "The hero was clad anew, and the item level went from %from% to %to%." } },
  }
  for slot, voices in pairs(NEW) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    if c.current or not c.l then return end
    local ch = Ld.change(c.l)
    if not ch or ch.from then return end
    if ch.g >= Ld.RICHER and ch.g >= n0(ch.a.g) * 0.5 then c.add(2, 8, "ldRicher", { gain = money(ch.g) })
    elseif ch.g <= -Ld.RICHER then c.add(2, 8, "ldPoorer", { loss = money(-ch.g) }) end
    if ch.il0 and ch.il1 and ch.il1 - ch.il0 >= Ld.GEAR_JUMP then
      c.add(2.5, 7, "ldGear", { from = tostring(ch.il0), to = tostring(ch.il1) })
    end
  end
end

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
function ns.startJourneyLedger()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  pcall(frame.RegisterEvent, frame, "PLAYER_LEVEL_UP")
  if ns.perfWatch then ns.perfWatch(frame, "JourneyLedger.lua") end
  frame:SetScript("OnEvent", function(_, event, a)
    if event == "PLAYER_LEVEL_UP" then
      ns.after(Ld.SNAP_DELAY, function()
        local ok, err = pcall(Ld.levelUp, a)
        if not ok and not Ld.errored then Ld.errored = true; ns.sayAs("journey", "journey ledger error: " .. plain(err)) end
      end)
    end
  end)
  -- "then" is where the journal stands when this first runs (after the paper doll fills in)
  ns.after(6, function()
    local ok, err = pcall(Ld.first)
    if not ok and not Ld.errored then Ld.errored = true; ns.sayAs("journey", "journey ledger error: " .. plain(err)) end
  end)
end

function ns.journeyLedgerDebugLines()
  local j = journal()
  local n = 0
  for _ in pairs(j.snaps) do n = n + 1 end
  return { string.format("journey ledger: %d level snapshots, first at level %s%s", n,
    type(j.snapFirst) == "table" and tostring(j.snapFirst.l) or "?", Ld.errored and " (an error was reported)" or "") }
end
