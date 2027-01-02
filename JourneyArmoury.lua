-- JourneyArmoury.lua: your arms and armour (J.arms, Ar; after JourneyBattles.lua).
-- Every piece you wear gets a record: where it came from, the level and day you put it on and, once it comes
-- off, how many levels you carried it and what replaced it.
--   journey.gear[slot]   = { id, name, q, il, t, l, src, k0, old } (the piece on now; old = worn before the
--                          journal saw it put on)
--   journey.retired      = { { id, name, q, il, slot, t, l, off, offL, src, by, byName, kills, old, told } }
--                          (newest last, Ar.RETIRED_KEPT kept)
--   journey.gearSrc[name] = { k, w, b, t, l }: where an item came from (CHAT_MSG_LOOT read through the client's
--                          own formats, in the context of a quest turned in, a merchant, the mailbox, the
--                          crafting window or a dungeon boss; ERR_AUCTION_WON_S for auction wins)
-- A piece that comes back to its slot within Ar.RESTORE_WAIT of coming off (a weapon swap, a fishing trip)
-- picks up its old record. When JourneyDeeds writes an upgrade over a piece carried for Ar.FAREWELL_LEVELS
-- levels or more, the moment becomes a farewell to the old piece. Weapons count the foes felled while worn
-- (Stats' kill total). The Arms page (after Trophies) shows what you wear and the old kit.
-- ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Ar = {}
J.arms = Ar

Ar.RETIRED_KEPT = 80
Ar.SOURCES_KEPT = 150
Ar.RESTORE_WAIT = 3 * 86400  -- a piece back in its slot within three days keeps its record
Ar.FAREWELL_LEVELS = 3       -- levels carried before a replacement is a farewell
Ar.FAREWELL_DAYS = 7         -- ... or days worn
Ar.QUEST_WINDOW = 6          -- seconds after a turn-in that an item received is its reward
Ar.BOSS_WINDOW = 120         -- seconds after a boss falls that loot is its loot

Ar.SLOTS = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
Ar.SLOT_NAMES = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [5] = "Chest", [6] = "Waist", [7] = "Legs",
  [8] = "Feet", [9] = "Wrists", [10] = "Hands", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket",
  [15] = "Back", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
Ar.WEAPON = { [16] = true, [17] = true, [18] = true }

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function level() return J.level and J.level() or 1 end
local function journal()
  local j = J.data()
  if type(j.gear) ~= "table" then j.gear = {} end
  if type(j.retired) ~= "table" then j.retired = {} end
  if type(j.gearSrc) ~= "table" then j.gearSrc = {} end
  return j
end
local function zone()
  local _, land = J.here()
  return land and plain(land) or nil
end
local function kills()
  local st = ns.stats and select(2, ns.stats.data())
  if ns.settingsLost or not st then st = ns.stats and (ns.stats.data()) end
  return st and type(st.totals) == "table" and n0(st.totals.kills) or 0
end
local function idOf(link) return tonumber(type(link) == "string" and link:match("item:(%d+)")) end
local function nameOf(link) return type(link) == "string" and link:match("%[(.-)%]") or nil end

-- What a slot holds now: { id, name, q, il, pole }, or nil.
function Ar.piece(slot)
  local link = try(GetInventoryItemLink, "player", slot)
  if type(link) ~= "string" then return nil end
  local name, _, q, il, _, _, sub = ns.itemInfo(link)
  name = nameOf(link) or name
  return { id = idOf(link), name = name and plain(name) or nil, q = tonumber(q), il = tonumber(il),
    pole = type(sub) == "string" and sub:find("Fishing") ~= nil }
end

----------------------------------------------------------------------------
-- Where things come from
----------------------------------------------------------------------------
local ctx = { quest = nil, questAt = 0, merchant = false, mail = false, craft = false, boss = nil, bossAt = 0 }
Ar.ctx = ctx

local function remember(name, src)
  name = plain(name)
  if name == "" then return end
  local j = journal()
  src.t, src.l = now(), level()
  j.gearSrc[name] = src
  local n, oldest, oldT = 0, nil, nil
  for k, s in pairs(j.gearSrc) do
    n = n + 1
    if type(s) ~= "table" or not oldT or n0(s.t) < oldT then oldest, oldT = k, type(s) == "table" and n0(s.t) or -1 end
  end
  if n > Ar.SOURCES_KEPT and oldest then j.gearSrc[oldest] = nil end
end

local function instanceName()
  local name, kind = try(ns.instanceInfo)
  if (kind == "party" or kind == "raid") and type(name) == "string" then return plain(name) end
end

-- A loot line: what it was and how it came to you.
function Ar.loot(text)
  local read = J.tales and J.tales.read
  if not read then return end
  local a, how = read(text, "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "You receive item: %sx%d."), "pushed"
  if not a then a = read(text, "LOOT_ITEM_PUSHED_SELF", "You receive item: %s.") end
  if not a then a, how = read(text, "LOOT_ITEM_CREATED_SELF_MULTIPLE", "You create: %sx%d."), "made" end
  if not a then a = read(text, "LOOT_ITEM_CREATED_SELF", "You create: %s.") end
  if not a then a, how = read(text, "LOOT_ITEM_SELF_MULTIPLE", "You receive loot: %sx%d."), "loot" end
  if not a then a = read(text, "LOOT_ITEM_SELF", "You receive loot: %s.") end
  if not a or type(a[1]) ~= "string" then return end
  local link = a[1]
  local name = nameOf(link) or link
  local _, _, _, _, _, _, _, _, slot = ns.itemInfo(link)
  if type(slot) == "string" and (slot == "" or slot == "INVTYPE_BAG" or slot == "INVTYPE_NON_EQUIP") then return end
  local t = GetTime()
  local inside = instanceName()
  local src
  if how == "made" or ctx.craft then src = { k = "craft" }
  elseif how == "pushed" and ctx.quest and t - ctx.questAt <= Ar.QUEST_WINDOW then src = { k = "quest", b = ctx.quest }
  elseif ctx.merchant then src = { k = "vendor", w = zone() }
  elseif ctx.mail then src = { k = "mail" }
  elseif inside and ctx.boss and t - ctx.bossAt <= Ar.BOSS_WINDOW then src = { k = "boss", b = ctx.boss, w = inside }
  elseif inside then src = { k = "dungeon", w = inside }
  else src = { k = "loot", w = zone() } end
  -- an auction win names the item before the mail brings it
  local j = journal()
  local had = j.gearSrc[plain(name)]
  if src.k == "mail" and type(had) == "table" and had.k == "auction" then return end
  remember(name, src)
end

function Ar.auctionWon(text)
  local read = J.tales and J.tales.read
  local a = read and read(text, "ERR_AUCTION_WON_S", "You won an auction for %s")
  if a and type(a[1]) == "string" then remember(nameOf(a[1]) or a[1], { k = "auction" }) end
end

-- "a reward for Sweet Amber", "looted in Westfall" ...
function Ar.srcText(src, old)
  if old then return "worn before this journal began" end
  if type(src) ~= "table" then return "found along the way" end
  local k = src.k
  if k == "quest" then return src.b and ("a reward for " .. plain(src.b)) or "a quest reward" end
  if k == "craft" then return "made with your own hands" end
  if k == "vendor" then return src.w and ("bought from a merchant in " .. plain(src.w)) or "bought from a merchant" end
  if k == "auction" then return "won at the auction house" end
  if k == "mail" then return "came in the mail" end
  if k == "boss" then return "taken from " .. plain(src.b or "a boss") .. (src.w and (" in " .. plain(src.w)) or "") end
  if k == "dungeon" then return src.w and ("found in " .. plain(src.w)) or "found in the deep" end
  if k == "loot" then return src.w and ("looted in " .. plain(src.w)) or "looted along the way" end
  return "found along the way"
end
function Ar.srcShort(src)
  if type(src) ~= "table" then return nil end
  local k = src.k
  if k == "quest" then return src.b and ("Reward: " .. plain(src.b)) or "Quest reward" end
  if k == "craft" then return "Crafted" end
  if k == "vendor" then return "Bought" end
  if k == "auction" then return "Won at auction" end
  if k == "boss" then return "From " .. plain(src.b or "a boss") end
  if k == "dungeon" then return src.w and ("From " .. plain(src.w)) or nil end
  if k == "loot" then return src.w and ("Looted in " .. plain(src.w)) or "Looted" end
end

----------------------------------------------------------------------------
-- What you wear
----------------------------------------------------------------------------
local function newRecord(p, slot, old)
  local j = journal()
  local src = p.name and j.gearSrc[p.name]
  return { id = p.id, name = p.name, q = p.q, il = p.il, t = now(), l = level(), src = type(src) == "table" and src or nil,
    k0 = Ar.WEAPON[slot] and kills() or nil, old = old or nil }
end

local function retire(slot, rec, by)
  local j = journal()
  rec.slot, rec.off, rec.offL = slot, now(), level()
  if by then rec.by, rec.byName = by.id, by.name end
  if rec.k0 then rec.kills = math.max(0, kills() - n0(rec.k0)) end
  table.insert(j.retired, rec)
  while #j.retired > Ar.RETIRED_KEPT do table.remove(j.retired, 1) end
end

-- The piece that came off this slot most recently, when it is this one and came off lately.
local function comeback(slot, p)
  local j = journal()
  for i = #j.retired, math.max(1, #j.retired - 20), -1 do
    local r = j.retired[i]
    if r.slot == slot and r.id == p.id then
      if now() - n0(r.off) <= Ar.RESTORE_WAIT and not r.told then
        table.remove(j.retired, i)
        r.slot, r.off, r.offL, r.by, r.byName, r.kills = nil, nil, nil, nil, nil, nil
        return r
      end
      return nil
    end
  end
end

function Ar.changed(slot)
  slot = tonumber(slot)
  if not slot or not Ar.SLOT_NAMES[slot] then return end
  local j = journal()
  local p, cur = Ar.piece(slot), j.gear[slot]
  if p and p.pole then return end -- a fishing pole is a tool, not a weapon: the sword waits for you
  if p and cur and p.id == cur.id then
    cur.il, cur.q = p.il or cur.il, p.q or cur.q
    return
  end
  if not p and not cur then return end
  if cur then retire(slot, cur, p) end
  j.gear[slot] = nil
  if p and p.id then j.gear[slot] = comeback(slot, p) or newRecord(p, slot) end
end

-- At start: seed a new journal's gear, and file what changed while the journal was closed.
function Ar.reconcile()
  local j = journal()
  local seeded = j.gearSeeded
  for _, slot in ipairs(Ar.SLOTS) do
    local p, cur = Ar.piece(slot), j.gear[slot]
    if p and p.id and not p.pole then
      if not cur then j.gear[slot] = newRecord(p, slot, not seeded)
      elseif cur.id ~= p.id then
        retire(slot, cur, p)
        j.gear[slot] = newRecord(p, slot)
      end
    end
  end
  j.gearSeeded = true
end

function Ar.averageLevel()
  local sum, n = 0, 0
  for _, slot in ipairs(Ar.SLOTS) do
    local p = Ar.piece(slot)
    if p and p.il and p.il > 0 then sum, n = sum + p.il, n + 1 end
  end
  if n == 0 then return nil end
  return math.floor(sum / n + 0.5)
end

----------------------------------------------------------------------------
-- Farewells: an upgrade over a piece you carried a long way
----------------------------------------------------------------------------
local FAREWELL = {
  "Hung up %old% after %levels% levels on the road; %item% takes its place",
  "Said goodbye to %old%, worn since level %from%. %item% has big boots to fill",
  "Retired %old% with honours after %levels% levels. Welcome, %item%",
  "%old% saw you from level %from% to %to%. Today %item% takes over",
  "Packed away %old%, a companion of %levels% levels, and put on %item%",
  "After %levels% levels together, %old% made way for %item%",
  "Thanked %old% for %levels% faithful levels and gave its place to %item%",
  "%old% had carried you since level %from%. It rests now; %item% carries on",
}
local FAREWELL_WEAPON = {
  "Laid down %old% after %kills% foes and %levels% levels. %item% has a lot to live up to",
  "%old% felled %kills% foes in your hands. Today it was set aside for %item%",
  "Hung %old% on the wall: %kills% foes from level %from% to %to%. %item% is drawn now",
  "Cleaned %old% one last time, after %kills% foes, and took up %item%",
}
local FAREWELL_OLD = {
  "Finally replaced %old%, worn since before this journal began, with %item%",
  "%old% had been with you longer than this book. %item% takes its place at last",
}
Ar.FAREWELL, Ar.FAREWELL_WEAPON, Ar.FAREWELL_OLD = FAREWELL, FAREWELL_WEAPON, FAREWELL_OLD

local function carried(r)
  return math.max(0, n0(r.offL) - n0(r.l)), math.max(0, n0(r.off) - n0(r.t))
end
function Ar.farewellFor(r)
  if type(r) ~= "table" or r.told then return nil end
  local levels, secs = carried(r)
  if not (levels >= Ar.FAREWELL_LEVELS or secs >= Ar.FAREWELL_DAYS * 86400 or (r.old and levels >= 1)) then return nil end
  local vars = { old = plain(r.name or "your old piece"), item = plain(r.byName or "something better"), levels = tostring(levels),
    from = tostring(n0(r.l)), to = tostring(n0(r.offL)), kills = tostring(n0(r.kills)) }
  local pool = r.old and FAREWELL_OLD or (n0(r.kills) >= 20 and FAREWELL_WEAPON) or FAREWELL
  if levels < 1 and not r.old then pool = { "Set aside %old%, worn for days on end, for %item%",
    "%old% had been on you for a long while; %item% takes over now" } end
  local text = J.fill(J.pick(pool, "farewell" .. vars.old .. n0(r.off)), vars)
  local detail = r.old and "Worn since before the journal" or ("Carried from level " .. vars.from .. " to " .. vars.to)
  if n0(r.kills) > 0 then detail = detail .. ", " .. vars.kills .. " foes felled" end
  return text, detail
end

do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    if kind == "upgrade" and type(extra) == "table" and extra.i then
      local ok, newText, newDetail, newSrc = pcall(function()
        local j = journal()
        local r
        for i = #j.retired, math.max(1, #j.retired - 10), -1 do
          local x = j.retired[i]
          if x.by == extra.i and now() - n0(x.off) <= 600 then r = x; break end
        end
        local src
        for _, slot in ipairs(Ar.SLOTS) do
          local g = j.gear[slot]
          if g and g.id == extra.i then src = g end
        end
        local t, d = Ar.farewellFor(r)
        if t then r.told = true end
        return t, d, src
      end)
      if ok then
        if newText then text = newText; detail = newDetail .. (detail and ("; " .. detail) or "") end
        local short = newSrc and Ar.srcShort(newSrc.src)
        if short then detail = (detail and (detail .. ". ") or "") .. short end
      end
      local e = add(kind, text, detail, extra)
      if ok and type(e) == "table" then
        if newText then e.fw = 1 end
        if newSrc and type(newSrc.src) == "table" and newSrc.src.k == "boss" and newSrc.src.b then
          e.fb, e.fn = plain(newSrc.src.b), plain(newSrc.name)
        end
      end
      return e
    end
    return add(kind, text, detail, extra)
  end
end

----------------------------------------------------------------------------
-- Chapters: a farewell is worth a sentence
----------------------------------------------------------------------------
local Vo = J.voice
if Vo and Vo.M and Vo.noticers then
  local NEW = {
    armsFarewell = {
      chronicle = { "%Old% was retired in this chapter, after long service.", "The record notes the end of %old%'s service.",
        "%name% set aside %old%, a piece worn through many levels." },
      fireside = { "And you finally let %old% go. It had a good run.", "Goodbye, %old%. You two went a long way together.",
        "You swapped out %old% at last. Bit of a lump in the throat?" },
      bard = { "%Old% was laid to rest, its long road ended.", "Farewell was bid to %old%, worn through many a verse.",
        "The song lets %old% go, and a new piece takes up the tune." } },
    armsFound = {
      chronicle = { "%Item% was taken from %boss% and worn at once.", "From %boss% came %item%, and %name% wore it." },
      fireside = { "%Boss% dropped %item%, and you put it straight on. Nice.", "You got %item% off %boss%. Worth the trip." },
      bard = { "From the hoard of %boss% came %item%.", "%Boss% fell, and %item% passed to the hero." } },
  }
  for slot, voices in pairs(NEW) do
    Vo.M[slot] = Vo.M[slot] or {}
    for voice, list in pairs(voices) do
      local to = Vo.M[slot][voice] or {}
      Vo.M[slot][voice] = to
      for _, line in ipairs(list) do to[#to + 1] = line end
    end
  end
  local function capital(s) return (tostring(s or ""):gsub("^%l", string.upper)) end
  Vo.noticers[#Vo.noticers + 1] = function(c)
    local fw, found
    for _, e in ipairs(c.events) do
      if e.k == "upgrade" and e.fw then fw = e end
      if e.k == "upgrade" and e.fb and e.fn then found = e end
    end
    if fw then
      local j = journal()
      for i = #j.retired, 1, -1 do
        local r = j.retired[i]
        if r.told and r.by == fw.i then
          local old = plain(r.name)
          c.add(3, 7, "armsFarewell", { old = old, Old = capital(old) })
          break
        end
      end
    end
    if found then
      local boss, item = plain(found.fb), plain(found.fn)
      c.add(2.5, 6, "armsFound", { boss = boss, Boss = capital(boss), item = item, Item = capital(item) })
    end
  end
end

----------------------------------------------------------------------------
-- The Arms page
----------------------------------------------------------------------------
local QUALITY_INK = { [0] = { 0.35, 0.33, 0.3, 1 }, [1] = { 0.22, 0.14, 0.07, 1 }, [2] = { 0.08, 0.42, 0.05, 1 },
  [3] = { 0.05, 0.27, 0.62, 1 }, [4] = { 0.43, 0.13, 0.6, 1 }, [5] = { 0.7, 0.35, 0.0, 1 } }
local QUALITY_LIGHT = { [0] = { 0.6, 0.6, 0.6 }, [1] = { 1, 1, 1 }, [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 },
  [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 } }
local function inkFor(C, q)
  q = tonumber(q) or 1
  if C.book then return QUALITY_INK[q] or QUALITY_INK[1] end
  local c = QUALITY_LIGHT[q] or QUALITY_LIGHT[1]
  return { c[1], c[2], c[3], 1 }
end
local function icon(id)
  local D = J.draw
  if D and D.itemIcon then return D.itemIcon(id, "INV_Chest_Chain") end
  return "INV_Chest_Chain"
end
local function plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end
local function dayOf(t)
  local D = J.draw
  return D and D.dayOf and D.dayOf(J.data(), t) or nil
end

local function itemRow(V, x, y, w, rec, line1, line2)
  local U, C = V.U, V.C
  local q = tonumber(rec.q) or 1
  local light = QUALITY_LIGHT[q] or QUALITY_LIGHT[1]
  J.draw.qualityIcon(U, icon(rec.id), x + 1, y + 1, 24, { light[1], light[2], light[3], 0.9 }, 1, plain(rec.name or "?"), line2)
  local h = U.T(line1, x + 34, y + 1, w - 38, "small", inkFor(C, q))
  h = h + U.T(line2, x + 34, y + h + 3, w - 38, "small", C.inkSoft or C.dim)
  return math.max(32, h + 8)
end

local function wornCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  local il = Ar.averageLevel()
  local n = 0
  for _, slot in ipairs(Ar.SLOTS) do if j.gear[slot] then n = n + 1 end end
  y = y + U.sectionTitle("WORN NOW", y, il and ("average item level " .. il) or nil)
  if n == 0 then
    return y + U.T("Nothing written yet. Every piece you put on gets a line here: where it came from and how long you carry it.",
      10, y, W - 20, "small", C.inkSoft) + 10
  end
  local lvl = level()
  for _, slot in ipairs(Ar.SLOTS) do
    local g = j.gear[slot]
    if g then
      local held = lvl - n0(g.l)
      local since = g.old and "since before the journal" or ("since level " .. n0(g.l) .. (held > 0 and (", " .. plural(held, "level") .. " now") or ""))
      local line2 = Ar.SLOT_NAMES[slot] .. "  -  " .. since
      if not g.old then line2 = line2 .. "; " .. Ar.srcText(g.src) end
      if g.k0 then
        local k = math.max(0, kills() - n0(g.k0))
        if k > 0 then line2 = line2 .. "; " .. plural(k, "foe") .. " felled" end
      end
      y = y + itemRow(V, 6, y, W - 12, g, plain(g.name or "?") .. (g.il and ("  (" .. g.il .. ")") or ""), line2)
    end
  end
  return y + 8
end

local function oldKitCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local j = journal()
  y = y + U.sectionTitle("THE OLD KIT", y, #j.retired > 0 and (plural(#j.retired, "piece") .. " retired") or nil)
  if #j.retired == 0 then
    return y + U.T("When a piece comes off for good, it is kept here with the levels it saw you through.", 10, y, W - 20, "small",
      C.inkSoft) + 10
  end
  local shown = 0
  for i = #j.retired, 1, -1 do
    if shown >= 12 then
      y = y + U.T("... and " .. (#j.retired - shown) .. " older pieces.", 10, y, W - 20, "small", C.inkSoft) + 6
      break
    end
    local r = j.retired[i]
    local levels = carried(r)
    local span = r.old and ("worn to level " .. n0(r.offL)) or (n0(r.l) == n0(r.offL) and ("level " .. n0(r.l))
      or ("levels " .. n0(r.l) .. " to " .. n0(r.offL)))
    local line2 = (Ar.SLOT_NAMES[r.slot] or "Gear") .. "  -  " .. span
    if not r.old then line2 = line2 .. "; " .. Ar.srcText(r.src) end
    if n0(r.kills) > 0 then line2 = line2 .. "; " .. plural(n0(r.kills), "foe") .. " felled" end
    if r.byName then line2 = line2 .. ". Replaced by " .. plain(r.byName) end
    local line1 = plain(r.name or "?") .. (levels >= Ar.FAREWELL_LEVELS and ("  -  " .. plural(levels, "level")) or "")
    y = y + itemRow(V, 6, y, W - 12, r, line1, line2)
    shown = shown + 1
  end
  return y + 8
end

-- The longest carried and the weapon that felled the most.
function Ar.records()
  local j = journal()
  local lvl = level()
  local all = {}
  for _, r in ipairs(j.retired) do
    if not r.old then all[#all + 1] = { r = r, levels = carried(r), kills = n0(r.kills) } end
  end
  for _, slot in ipairs(Ar.SLOTS) do
    local g = j.gear[slot]
    if g and not g.old then
      all[#all + 1] = { r = g, levels = lvl - n0(g.l), kills = g.k0 and math.max(0, kills() - n0(g.k0)) or 0, now = true }
    end
  end
  table.sort(all, function(a, b) if a.levels ~= b.levels then return a.levels > b.levels end return n0(a.r.t) < n0(b.r.t) end)
  local long = {}
  for i = 1, math.min(3, #all) do if all[i].levels > 0 then long[#long + 1] = all[i] end end
  local blade
  for _, x in ipairs(all) do if x.kills > 0 and (not blade or x.kills > blade.kills) then blade = x end end
  local sources = {}
  for _, x in ipairs(all) do
    local k = type(x.r.src) == "table" and x.r.src.k or nil
    if k then sources[k] = (sources[k] or 0) + 1 end
  end
  return long, blade, sources
end

local SOURCE_WORDS = { quest = "quest rewards", craft = "crafted", vendor = "bought", auction = "won at auction",
  boss = "taken from bosses", dungeon = "found in dungeons", loot = "looted", mail = "by mail" }

local function recordsCard(V, y)
  local U, C, W = V.U, V.C, V.W
  local long, blade, sources = Ar.records()
  if #long == 0 and not blade then return y end
  y = y + U.sectionTitle("FAITHFUL OLD FRIENDS", y)
  for _, x in ipairs(long) do
    local r = x.r
    local line2 = plural(x.levels, "level") .. (x.now and ", and still on you" or "") .. "  -  " .. Ar.srcText(r.src)
    y = y + itemRow(V, 6, y, W - 12, r, plain(r.name or "?"), line2)
  end
  if blade then
    y = y + 4
    U.T("THE BLADE THAT DID THE MOST", 10, y, W - 20, "label", C.inkSoft)
    y = y + 18
    y = y + itemRow(V, 6, y, W - 12, blade.r, plain(blade.r.name or "?"),
      plural(blade.kills, "foe") .. " felled" .. (blade.now and ", and counting" or ""))
  end
  local parts = {}
  for _, k in ipairs({ "quest", "boss", "dungeon", "loot", "craft", "vendor", "auction", "mail" }) do
    if sources[k] then parts[#parts + 1] = sources[k] .. " " .. SOURCE_WORDS[k] end
  end
  if #parts > 0 then
    y = y + 4 + U.T("Where your gear came from: " .. table.concat(parts, ", ") .. ".", 10, y + 4, W - 20, "small", C.inkSoft) + 6
  end
  return y + 6
end

function Ar.page(V, y)
  local ly = wornCard(V.L, y)
  local ry = oldKitCard(V.R, y)
  ry = recordsCard(V.R, ry)
  return ly, ry
end
J.addPage("Arms", "Your arms and armour: what you wear, where each piece came from, and the old kit that saw you here.",
  Ar.page, "Trophies")

----------------------------------------------------------------------------
-- Start
----------------------------------------------------------------------------
local frame
local function questTitle(id)
  id = tonumber(id)
  if not id then return nil end
  local title = (Q.questName and Q.questName(id)) or try(C_QuestLog and C_QuestLog.GetTitleForQuestID, id)
  return type(title) == "string" and plain(title) or nil
end
function ns.startJourneyArmoury()
  if frame then return end
  journal()
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "CHAT_MSG_LOOT", "CHAT_MSG_SYSTEM", "QUEST_TURNED_IN", "MERCHANT_SHOW",
    "MERCHANT_CLOSED", "MAIL_SHOW", "MAIL_CLOSED", "TRADE_SKILL_SHOW", "TRADE_SKILL_CLOSE", "ENCOUNTER_END", "BOSS_KILL" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyArmoury.lua") end
  frame:SetScript("OnEvent", function(_, event, a, b, c, d, e)
    local ok, err = pcall(function()
      if event == "PLAYER_EQUIPMENT_CHANGED" then return Ar.changed(a)
      elseif event == "CHAT_MSG_LOOT" then return Ar.loot(a)
      elseif event == "CHAT_MSG_SYSTEM" then return Ar.auctionWon(a)
      elseif event == "QUEST_TURNED_IN" then ctx.quest, ctx.questAt = questTitle(a), GetTime()
      elseif event == "MERCHANT_SHOW" then ctx.merchant = true
      elseif event == "MERCHANT_CLOSED" then ctx.merchant = false
      elseif event == "MAIL_SHOW" then ctx.mail = true
      elseif event == "MAIL_CLOSED" then ctx.mail = false
      elseif event == "TRADE_SKILL_SHOW" then ctx.craft = true
      elseif event == "TRADE_SKILL_CLOSE" then ctx.craft = false
      elseif event == "ENCOUNTER_END" then
        if tonumber(e) == 1 and type(b) == "string" then ctx.boss, ctx.bossAt = plain(ns.enEncounter(b, a)), GetTime() end
      elseif event == "BOSS_KILL" then
        if type(b) == "string" then ctx.boss, ctx.bossAt = plain(ns.enEncounter(b, a)), GetTime() end
      end
    end)
    if not ok and not Ar.errored then Ar.errored = true; ns.sayAs("journey", "journey arms error: " .. plain(err)) end
  end)
  -- the client fills the paper doll a moment after login
  ns.after(5, function()
    local ok, err = pcall(Ar.reconcile)
    if not ok and not Ar.errored then Ar.errored = true; ns.sayAs("journey", "journey arms error: " .. plain(err)) end
  end)
end

function ns.journeyArmouryDebugLines()
  local j = journal()
  local n, s = 0, 0
  for _ in pairs(j.gear) do n = n + 1 end
  for _ in pairs(j.gearSrc) do s = s + 1 end
  return { string.format("journey arms: %d worn, %d retired, %d sources remembered%s", n, #j.retired, s,
    Ar.errored and " (an error was reported)" or "") }
end
