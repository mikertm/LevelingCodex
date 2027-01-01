-- The best picks: every item in the catalog you could go and get now, compared with what you wear,
-- kept as the best few for each slot and for each place. The search runs L.RANK_MS a frame and waits
-- out fights; it only starts when the page is opened, and is kept until your gear, level or build
-- changes (the last answer stays on screen while a new one is worked out).
local _, ns = ...
local L = ns.loot
local B = { KEEP = 5, AHEAD = 5, SALE_DAYS = 2 }
L.best = B
-- Sources you can count on (a quest, a vendor, a recipe, a boss, a named rare) make the lists. What
-- any enemy or chest might drop once in a thousand kills has a list of its own.
B.GROUPS = { "all", "quests", "dungeons", "raids", "buy", "drops", "auction" }
local GROUP = { quest = "quests", boss = "dungeons", vendor = "buy", craft = "buy", reputation = "buy", pvp = "buy",
  rare = "drops", creature = "drops", object = "drops", dungeonTrash = "drops", raidTrash = "drops" }
local LUCKY = { creature = true, object = true, dungeonTrash = true, raidTrash = true }
local ORDER = { quest = 1, vendor = 2, craft = 3, reputation = 4, boss = 5, rare = 6, pvp = 7, creature = 8, object = 9,
  dungeonTrash = 10, raidTrash = 11 }
local PAIR = { [12] = 11, [14] = 13 }
-- Two-handers have a line of their own: one of them stands against a weapon and an off-hand together.
local TWO = 99
local SLOTS = {}
for _, n in ipairs(L.slotOrder or {}) do
  if not PAIR[n] then SLOTS[#SLOTS + 1] = n end
  if n == 16 then SLOTS[#SLOTS + 1] = TWO end
end
function B.slotName(n) return n == TWO and "Two-hand" or ((L.slotNames[n] or ""):gsub(" 1$", "")) end
local function clock() return type(debugprofilestop) == "function" and debugprofilestop() or nil end
local function group(s)
  if s.type == "boss" and (s.raid or ((ns.lootData.access or {}).raids or {})[s.instance]) then return "raids" end
  return GROUP[s.type]
end
local function hidden()
  local c = ns.charDB()
  if type(c.lootHidden) ~= "table" then c.lootHidden = {} end
  return c.lootHidden
end
local done, job
-- A search passes over what you hid, so bringing something back asks for a new one.
local function bringBack() if done and done.skipped then done.key = nil end; if job then job.key = nil end end
function B.hide(id, on) hidden()[id] = on and true or nil; if not on then bringBack() end end
function B.hiddenCount() local n = 0; for _ in pairs(hidden()) do n = n + 1 end; return n end
function B.showAll() ns.charDB().lootHidden = nil; bringBack() end

local function better(a, b)
  if a.gain ~= b.gain then return a.gain > b.gain end
  if a.level ~= b.level then return a.level < b.level end
  return a.id < b.id
end
-- Puts a row in a short list, best first; the last one falls off.
local function put(list, row)
  local n = #list
  for i = 1, n do if list[i].id == row.id then return end end
  if n >= B.KEEP and not better(row, list[n]) then return end
  local i = n + 1
  while i > 1 and better(row, list[i - 1]) do i = i - 1 end
  table.insert(list, i, row)
  list[B.KEEP + 1] = nil
end
local function place(s)
  if s.type == "craft" then
    local p = s.profession or ""
    return "Crafted: " .. p:sub(1, 1) .. p:sub(2):lower(), "craft"
  end
  if s.type == "pvp" then return "PvP vendors", "pvp" end
  if s.dungeon then return s.dungeon, group(s) == "raids" and "raidTrash" or "boss" end
  if s.zone then return s.zone, s.type == "quest" and "quest" or "rare" end
end

local price = {}
-- What it sells for now, when the auction house has it. Random "of the ..." gear is priced by its
-- bonus, which the catalog doesn't know.
local function onSale(it)
  local A = ns.auction
  if not (it.tradable and not it.random and A and A.price) then return end
  for k in pairs(price) do price[k] = nil end
  local p = L.call(A.price, it.id, price)
  if not p or (tonumber(p.n) or 0) <= 0 or (tonumber(p.low) or 0) <= 0 then return end
  -- A listing lasts two days: one seen before that is gone.
  local now = tonumber((L.call(GetServerTime or time)))
  if now and tonumber(p.at) and now - p.at > B.SALE_DAYS * 86400 then return end
  return p.low, tonumber(p.at)
end

local function look(job, id, required)
  local data, ctx = ns.lootData, job.ctx
  if required > job.top then return end
  if required > 0 and required < ctx.level - 25 then return end
  if hidden()[id] then job.skipped = true return end
  local it = data.items[id]
  if not it or it.quality == 0 then return end
  -- Gear only an engineer can wear waits until the game has told us your skills.
  if it.restrictions and it.restrictions.skill and not ctx.professions then return end
  if it.slot == "INVTYPE_2HWEAPON" and L.prefersShield(ctx) then return end
  local sources, earliest = L.sources(id, { accessLevel = job.top }, ctx)
  local sale, seen = onSale(it)
  if #sources == 0 and not sale then return end
  local r = L.compare(it, ctx)
  local f = r.future
  local gain
  if f then gain = f.verdict == "upgrade" and (f.percent or f.delta)
  elseif r.verdict == "upgrade" and r.confidence == "complete" then gain = r.percent or r.delta end
  if not gain or gain <= 0 then return end
  -- a share of your whole gear score, unless nothing you wear has one yet
  local whole = (f and f.percent or not f and r.percent) and true or nil
  local slot = r.replacedSlots and r.replacedSlots[1]
  slot = it.slot == "INVTYPE_2HWEAPON" and TWO or PAIR[slot] or slot
  if not slot then return end
  local train
  for _, why in ipairs(f and f.eligibleWhy or r.eligibleWhy or {}) do train = train or why:match("^Train .+ first$") end
  local function row(source, level)
    return { id = id, name = it.name, train = train, icon = it.icon, quality = it.quality, slot = slot, gain = gain, whole = whole, source = source and source.id,
      quest = source and source.quest, estimate = (f and f.estimate or r.estimate) and true or nil, level = math.max(required, level or 1) }
  end
  local function into(name, entry)
    local slots = job.groups[name]
    slots[slot] = slots[slot] or {}
    put(slots[slot], entry)
  end
  if sale then
    local entry = row(nil, required)
    entry.price, entry.seenAt = sale, seen
    into("auction", entry)
  end
  local first, sure = {}, nil
  for _, s in ipairs(sources) do
    local g = group(s)
    if g then
      if not first[g] or ORDER[s.type] < ORDER[first[g].type] then first[g] = s end
      if not LUCKY[s.type] then
        if not sure or ORDER[s.type] < ORDER[sure.type] then sure = s end
        local name, kind = place(s)
        if name then
          local p = job.places[name]
          if not p then p = { name = name, kind = kind, instance = s.instance, slots = {}, n = 0 }; job.places[name] = p end
          if p.last ~= id then p.last = id; p.n = p.n + 1 end
          p.slots[slot] = p.slots[slot] or {}
          put(p.slots[slot], row(s, earliest))
        end
      end
    end
  end
  if sure then into("all", row(sure, earliest)) end
  for g, s in pairs(first) do into(g, row(s, earliest)) end
end

local function finish(j)
  for _, p in pairs(j.places) do p.last = nil end
  done = { key = j.key, skipped = j.skipped, groups = j.groups, places = j.places }
  job = nil
  B.runs = (B.runs or 0) + 1
end
local function step(j)
  if job ~= j then return end
  if L.call(InCombatLockdown) then ns.after(1, function() step(j) end) return end
  local data = ns.lootData
  local t0 = clock()
  while j.slot <= #j.order do
    local ids, levels = data.bySlot[j.order[j.slot]], (data.bySlotLevel or {})[j.order[j.slot]]
    while j.i < #ids do
      j.i = j.i + 1
      j.seen = j.seen + 1
      look(j, ids[j.i], levels and levels[j.i] or data.items[ids[j.i]].requiredLevel or 0)
      if t0 and clock() - t0 > L.RANK_MS then
        B.slices = (B.slices or 0) + 1
        ns.after(0, function() step(j) end)
        return
      end
    end
    j.slot, j.i = j.slot + 1, 0
  end
  finish(j)
  if j.late and B.onReady then B.onReady() end
end
local function open(row, ctx)
  return not hidden()[row.id] and not (row.quest and L.questDone(row.quest, ctx))
end
-- A full short list whose every pick is hidden or turned in by now: there may be more below it.
local function spent(slots, ctx)
  for _, list in pairs(slots) do
    if #list >= B.KEEP then
      local left
      for _, row in ipairs(list) do if open(row, ctx) then left = true break end end
      if not left then return true end
    end
  end
end
local function stale(result, ctx)
  for _, slots in pairs(result.groups) do if spent(slots, ctx) then return true end end
  for _, p in pairs(result.places) do if spent(p.slots, ctx) then return true end end
end
-- The answer for your gear now: result (nil until the first is in), progress 0-1 while one is being
-- worked out. ahead: levels to look past yours.
function B.picks(ctx, ahead)
  local data = ns.lootData
  if not data or not data.bySlot or ctx.preview or not (ctx.snapshot and ctx.snapshot.equipmentKnown) or not ctx.profile then return end
  local top = math.min(60, ctx.level + (ahead or 0))
  local A = ns.auction
  local key = top .. "|" .. (ctx.faction or "") .. "|" .. tostring(A and A.lastScanAt and L.call(A.lastScanAt) or "")
    .. "|" .. L.equip.signature(ctx, ctx.snapshot, true)
  if done and done.key == key then
    if not stale(done, ctx) then return done end
    done.key = nil
  end
  if not job or job.key ~= key then
    local order, total = {}, 0
    for slot, ids in pairs(data.bySlot) do
      if #L.slotsFor(slot) > 0 then order[#order + 1] = slot; total = total + #ids end
    end
    table.sort(order)
    job = { key = key, ctx = ctx, top = top, order = order, slot = 1, i = 0, seen = 0, total = math.max(1, total), places = {}, groups = {} }
    for _, g in ipairs(B.GROUPS) do job.groups[g] = {} end
    local mine = job
    step(mine)
    if done and done.key == key then return done end
    mine.late = true
  end
  return done, job.seen / job.total
end

-- The best of each slot's list, the biggest gain first. A quest gives one reward, so a second pick
-- from the same quest gives way to that slot's next best. Returns the rows and what they add up to.
local function choose(slots, ctx)
  local rows, used, taken = {}, {}, {}
  while true do
    local pick
    for _, n in ipairs(SLOTS) do
      if not taken[n] then
        for _, row in ipairs(slots[n] or {}) do
          if open(row, ctx) and not (row.quest and used[row.quest]) then
            if not pick or better(row, pick) then pick = row end
            break
          end
        end
      end
    end
    if not pick then break end
    rows[#rows + 1], taken[pick.slot] = pick, pick.gain
    if pick.quest then used[pick.quest] = true end
  end
  local total = 0
  for n, gain in pairs(taken) do
    if n ~= TWO and n ~= 16 and n ~= 17 then total = total + gain end
  end
  return rows, total + math.max(taken[TWO] or 0, (taken[16] or 0) + (taken[17] or 0)), taken
end
-- One row per slot; and the slots nothing better was found for.
function B.bySlot(result, name, ctx)
  local rows, _, taken = choose(result.groups[name], ctx)
  local none = {}
  for _, n in ipairs(SLOTS) do
    if n ~= TWO and not taken[n] and not (taken[TWO] and (n == 16 or n == 17)) then none[#none + 1] = n end
  end
  return rows, none
end
-- Places by what a visit could do for you: the best item of each slot there, added up.
function B.byPlace(result, ctx)
  local out = {}
  for _, p in pairs(result.places) do
    local rows, total = choose(p.slots, ctx)
    if #rows > 0 then
      out[#out + 1] = { name = p.name, kind = p.kind, instance = p.instance, rows = rows, total = total, whole = rows[1].whole, n = p.n }
    end
  end
  table.sort(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.name < b.name end)
  return out
end
function B.debugLine()
  return string.format("loot best picks: %d searches, %d slices%s", B.runs or 0, B.slices or 0, job and ", one running" or "")
end
