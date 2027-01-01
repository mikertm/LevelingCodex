-- AuctionUpgrades.lua (ns.auctionUpgrades, Up): better gear on the auction house for you and your other
-- characters. Every piece of gear the last scan saw listed is rated by the Codex's own gear scores
-- (LootCompare.lua) against what the chosen character wears (Characters.lua's records), a slice of a
-- frame at a time, and the upgrades are ranked by how much they add or by how little they cost. The
-- Upgrades page (AuctionPanel.lua) draws it. Buying is AuctionTrade.lua's flow: one click finds the
-- listing, the next buys it, nothing without a click.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local Up = {}
ns.auctionUpgrades = Up

Up.SLICE_MS = 3           -- the rating's share of a frame (the whole pass at once without the clock)
Up.REBUILD = 60           -- seconds between two ratings when only prices changed
Up.SEEN = 1800            -- an "of the ..." version counts as listed when seen this close to the item itself
Up.OVER = 1.05            -- buys at most this much over the price shown
Up.AHEAD = 5              -- "Soon" shows gear up to this many levels ahead

Up.SLOTS = {
  { "All slots", "all", "Every slot." },
  { "Armor", "armor", "Head to feet, back and shields." },
  { "Weapons", "weapons", "Main hand, off hand and ranged." },
  { "Jewelry", "jewelry", "Necks, rings and trinkets." },
}
Up.SORTS = {
  { "Upgrade", "percent", "What improves the whole set the most comes first." },
  { "Price", "price", "The cheapest upgrade first." },
  { "Value", "value", "The most upgrade for each gold piece first." },
}
Up.PRICES = { { "My gold", "mine" }, { "1g", 10000 }, { "5g", 50000 }, { "20g", 200000 }, { "Any", "any" } }

local ARMOR, WEAPONS, JEWELRY = "armor", "weapons", "jewelry"
local KINDS = {
  INVTYPE_HEAD = { ARMOR, 1, "Head" }, INVTYPE_SHOULDER = { ARMOR, 3, "Shoulder" }, INVTYPE_CLOAK = { ARMOR, 15, "Back" },
  INVTYPE_CHEST = { ARMOR, 5, "Chest" }, INVTYPE_ROBE = { ARMOR, 5, "Chest" }, INVTYPE_WRIST = { ARMOR, 9, "Wrist" },
  INVTYPE_HAND = { ARMOR, 10, "Hands" }, INVTYPE_WAIST = { ARMOR, 6, "Waist" }, INVTYPE_LEGS = { ARMOR, 7, "Legs" },
  INVTYPE_FEET = { ARMOR, 8, "Feet" }, INVTYPE_SHIELD = { ARMOR, 17, "Shield" },
  INVTYPE_NECK = { JEWELRY, 2, "Neck" }, INVTYPE_FINGER = { JEWELRY, 11, "Ring" }, INVTYPE_TRINKET = { JEWELRY, 13, "Trinket" },
  INVTYPE_WEAPON = { WEAPONS, 16, "One-hand" }, INVTYPE_WEAPONMAINHAND = { WEAPONS, 16, "Main hand" },
  INVTYPE_2HWEAPON = { WEAPONS, 16, "Two-hand" }, INVTYPE_WEAPONOFFHAND = { WEAPONS, 17, "Off hand" },
  INVTYPE_HOLDABLE = { WEAPONS, 17, "Held in off hand" }, INVTYPE_RANGED = { WEAPONS, 18, "Ranged" },
  INVTYPE_RANGEDRIGHT = { WEAPONS, 18, "Ranged" }, INVTYPE_THROWN = { WEAPONS, 18, "Thrown" }, INVTYPE_RELIC = { WEAPONS, 18, "Relic" },
}

local function now() return tonumber(try(time)) or 0 end
local function clock() return type(debugprofilestop) == "function" and debugprofilestop() or nil end
local function money() return tonumber(try(GetMoney)) or 0 end
local function redraw()
  if ns.auctionPanel and ns.auctionPanel.shown() and ns.auctionPanel.page() == "upgrades" then ns.auctionPanel.refresh() end
end

----------------------------------------------------------------------------
-- Who and how much
----------------------------------------------------------------------------

-- The characters an auction here can dress: you, then your others of this realm and faction.
function Up.characters()
  local Ch = ns.characters
  if not Ch then return {} end
  return Ch.list({ realm = Ch.realm(), faction = try(UnitFactionGroup, "player") })
end
-- The chosen one (Up.who = its key), else you.
function Up.character()
  local list = Up.characters()
  for _, c in ipairs(list) do if c.key == Up.who then return c, list end end
  if not list[1] and ns.characters then
    -- the first seconds after login: nothing filed yet
    ns.characters.save(true)
    list = Up.characters()
  end
  return list[1], list
end
function Up.maxPrice()
  local p = ns.db().upgradePrice or "mine"
  if p == "any" then return math.huge end
  return tonumber(p) or money()
end

----------------------------------------------------------------------------
-- The rating, in slices
----------------------------------------------------------------------------

local results = {}        -- character key -> { sig, stamp, at, rows, info }
local job
local boughtNow, gone, asked = {}, {}, {}
local function rowKey(id, suffix) return suffix and (id .. ":" .. suffix) or id end

-- What the rating of a character depends on besides prices: level, build and its weights, what it can
-- wear, worn gear (LootEquip.lua) and profession skills.
local function signature(c, ctx)
  local skills = {}
  for line, rank in pairs(ctx.professions or {}) do skills[#skills + 1] = line .. "=" .. rank end
  table.sort(skills)
  return c.key .. "|" .. ns.loot.equip.signature(ctx, ctx.snapshot or {}, true) .. "|" .. table.concat(skills, ",")
end

-- An alt's worn gear still on its way from the server: nothing in that slot can be compared yet.
local wornAsked = {}
local function wornLoading(c, ctx)
  if c.me then return false end
  for _, slot in ipairs(ns.loot.slotOrder) do
    local it = ctx.snapshot.slots[slot]
    if it and (it.state == "loading" or it.complete and it.complete.stats == false) then
      if ns.loot.waiting then ns.loot.waiting[it.id] = true end
      if type(C_Item) == "table" then try(C_Item.RequestLoadItemDataByID, it.id) end
      wornAsked[c.key] = (wornAsked[c.key] or 0) + 1
      return wornAsked[c.key] <= 4
    end
  end
  return false
end

-- A row when this item (or this "of the ..." version) is an upgrade for ctx, now or within reach.
local function rate(item, ctx, id, kind, price, n, at, suffix, ilvl)
  local r = ns.loot.compare(item, ctx)
  local soon
  local percent, delta, verdict = r.percent, r.delta, r.verdict
  if r.future then
    soon, verdict, percent, delta = r.future.level, r.future.verdict, r.future.percent, r.future.delta
  end
  if verdict ~= "upgrade" or not delta or delta <= 0 or (not r.future and r.confidence ~= "complete") then
    return nil, item.state == "loading" or (item.complete and item.complete.stats == false)
  end
  local k = KINDS[kind] or { ARMOR, 0, "Gear" }
  local notes, train = {}, nil
  for _, line in ipairs(r.future and r.future.notes or r.notes or {}) do
    notes[#notes + 1] = line
    if line:find("^Train ") then train = true end
  end
  local replaces = {}
  for _, it in ipairs(r.baseline or {}) do replaces[#replaces + 1] = { name = it.name, key = it.key, quality = it.quality } end
  return { id = id, suffix = suffix, ilvl = ilvl, key = rowKey(id, suffix), itemKey = item.key or ("item:" .. id),
    name = item.name, icon = item.icon, quality = item.quality or 1, level = item.level, needs = item.requiredLevel or 0,
    group = k[1], slot = k[2], slotName = k[3], price = price, n = n, at = at, soon = soon, train = train,
    percent = percent, delta = delta, value = (percent or delta) / math.max(1, price / 10000),
    fills = #replaces == 0, replaces = replaces, statDelta = r.statDelta, notes = notes }
end

local function build(c, ctx, sig)
  local data, store = ns.lootData, ns.auction.store().items
  local L = ns.loot
  local ids = {}
  for kind in pairs(KINDS) do
    for _, id in ipairs(data.bySlot[kind] or {}) do
      local it = store[id]
      if type(it) == "table" and (tonumber(it.n) or 0) > 0 and (tonumber(it.low) or 0) > 0 then ids[#ids + 1] = { id, kind } end
    end
  end
  local j = { who = c.key, sig = sig, stamp = ns.auction.version, ids = ids, i = 0, rows = {},
    info = { listed = #ids, unknown = 0, waiting = 0 } }
  job = j
  j.again = wornLoading(c, ctx) or nil
  local reach = (ctx.level or 1) + Up.AHEAD
  local function one(id, kind)
    local base, it = data.items[id], store[id]
    if not base or type(it) ~= "table" or (base.requiredLevel or 0) > reach then return end
    if L.eligible(base, ctx, {}, nil, true).state == "no" then return end
    if not base.random then
      local row = rate(base, ctx, id, kind, it.low, it.n, it.at, nil, nil)
      if row then row.itemKey = "item:" .. id; j.rows[#j.rows + 1] = row end
      return
    end
    -- "of the ..." gear: each version has its own bonus and its own price
    local any
    for suffix in pairs(type(it.vars) == "table" and it.vars or {}) do
      local v = ns.auction.variantPrice(id, suffix)
      if v and v.low and (v.n or 0) > 0 and (tonumber(v.at) or 0) >= (tonumber(it.at) or 0) - Up.SEEN then
        any = true
        local item = L.item("item:" .. id .. ":0:0:0:0:0:" .. suffix)
        local row, loading
        if item then row, loading = rate(item, ctx, id, kind, v.low, v.n, v.at, suffix, v.ilvl) end
        if row then j.rows[#j.rows + 1] = row
        elseif loading then
          j.info.waiting = j.info.waiting + 1
          if not asked[id] and type(C_Item) == "table" then
            asked[id] = true
            if L.waiting then L.waiting[id] = true end -- Loot.lua reads it again once it's in
            try(C_Item.RequestLoadItemDataByID, id)
            j.again = true
          end
        end
      end
    end
    if not any then j.info.unknown = j.info.unknown + 1 end
  end
  local function step()
    if job ~= j then return end
    local t0 = clock()
    while j.i < #ids do
      j.i = j.i + 1
      one(ids[j.i][1], ids[j.i][2])
      if t0 and clock() - t0 > Up.SLICE_MS and j.i < #ids then
        Up.slices = (Up.slices or 0) + 1
        ns.after(0, step)
        return
      end
    end
    job = nil
    -- what you just bought stays on the list, in the mail, until the gear changes
    for _, b in pairs(boughtNow) do
      if b.who == j.who and b.row and b.sig == j.sig then
        local listed
        for _, r in ipairs(j.rows) do if r.key == b.row.key then listed = true end end
        if not listed then j.rows[#j.rows + 1] = b.row end
      end
    end
    results[j.who] = { sig = j.sig, stamp = j.stamp, at = now(), rows = j.rows, info = j.info }
    Up.version = (Up.version or 0) + 1
    -- bonuses still loading: once more when they've had time to arrive
    if j.again then
      ns.after(3, function()
        local res = results[j.who]
        if res then res.sig = nil end
        redraw()
      end)
    end
    if Up.sliced then redraw() end
  end
  -- opening the page draws first; the rating starts a frame later
  Up.sliced = Up.SLICE_MS < 1e6
  if Up.sliced then ns.after(0, step) else step() end
end

-- Every upgrade for a character, unfiltered: rows, info { listed, unknown, waiting }, building.
-- nil, why when it can't be rated. Starts a rating when the gear changed, or the prices did a while ago.
function Up.all(c)
  if not (ns.loot and ns.lootData and ns.lootData.bySlot) then return nil, "The gear ratings aren't loaded (Loot Codex)." end
  if not c then return nil, "No character to rate gear for yet." end
  local ctx, why = ns.characters.context(c)
  if not ctx or not ctx.profile then return nil, (c.me and "Your gear" or "This character's gear") .. " can't be rated yet" .. (why and (": " .. why) or "") .. "." end
  local sig = signature(c, ctx)
  local have = results[c.key]
  local stale = not have or have.sig ~= sig
  local priced = have and have.stamp ~= ns.auction.version and now() - have.at >= Up.REBUILD
  if (stale or priced) and not ns.auction.scanning() and not (job and job.who == c.key and job.sig == sig) then
    build(c, ctx, sig)
    have = results[c.key]
  end
  -- another set of gear or another level: the old answers would be wrong, not just old
  if have and have.sig and have.sig ~= sig then have = nil end
  return have and have.rows or {}, have and have.info or { listed = 0, unknown = 0, waiting = 0 }, job ~= nil or not have
end

-- The rows a page shows: opts = { slot, sort, soon, best }. The page redraws often: the list is kept
-- until a price, the rating or a choice changes.
local shownKey, shownRows, shownInfo
function Up.rows(c, opts)
  local all, info, building = Up.all(c)
  if not all then return nil, info end
  local most = Up.maxPrice()
  local sort = opts.sort or "percent"
  local key = table.concat({ c.key, opts.slot or "all", sort, tostring(opts.soon), tostring(opts.best), most, ns.auction.version or 0,
    Up.version or 0, Up.changes or 0, tostring(all) }, "|")
  if key == shownKey then return shownRows, shownInfo, building end
  local function before(a, b)
    local x, y = a[sort] or a.delta, b[sort] or b.delta
    if x ~= y then if sort == "price" then return x < y end return x > y end
    if a.price ~= b.price then return a.price < b.price end
    return tostring(a.key) < tostring(b.key)
  end
  local out, dear, top = {}, 0, {}
  local items = ns.auction.store().items
  for _, r in ipairs(all) do
    local g = gone[r.key]
    -- a search since the last rating already knows the price, or that it sold
    local it = items[r.id]
    local sold = type(it) == "table" and it.n == 0
    if boughtNow[c.key .. "/" .. r.key] then sold, g = nil, nil end
    if not r.suffix and not sold and type(it) == "table" and (tonumber(it.low) or 0) > 0 and it.low ~= r.price then
      r.price, r.at, r.n = it.low, it.at, it.n
      r.value = (r.percent or r.delta) / math.max(1, it.low / 10000)
    end
    if (opts.slot or "all") ~= "all" and r.group ~= opts.slot then -- another slot
    elseif r.soon and not opts.soon then -- not wearable yet
    elseif sold or g and (tonumber(r.at) or 0) <= g then -- its last listing went
    elseif r.price > most then dear = dear + 1
    elseif opts.best then
      if not top[r.slot] or before(r, top[r.slot]) then top[r.slot] = r end
    else out[#out + 1] = r end
  end
  for _, r in pairs(top) do out[#out + 1] = r end
  table.sort(out, before)
  shownKey, shownRows = key, out
  shownInfo = { listed = info.listed, unknown = info.unknown, waiting = info.waiting, dear = dear, total = #all }
  return out, shownInfo, building
end

-- The stat changes of a row, biggest first: { { name, change } }.
function Up.stats(r)
  local names, out = ns.loot.STAT_NAMES or {}, {}
  for k, n in pairs(r.statDelta or {}) do
    if names[k] and math.abs(n) >= 0.05 then out[#out + 1] = { name = names[k], change = n } end
  end
  table.sort(out, function(a, b)
    if math.abs(a.change) ~= math.abs(b.change) then return math.abs(a.change) > math.abs(b.change) end
    return a.name < b.name
  end)
  return out
end

----------------------------------------------------------------------------
-- Buying (AuctionTrade.lua)
----------------------------------------------------------------------------

local function deal(c, r)
  return { id = r.id, name = r.name, kind = "shop", upgrade = true, rowKey = r.key, forWho = not c.me and c.name or nil,
    want = 1, maxUnit = math.ceil(r.price * Up.OVER), low = r.price, worth = r.price, suffix = r.suffix,
    exactKey = r.suffix and ns.auctionTrade.variantKey(r.id, r.suffix, r.ilvl) or nil }
end
-- This row's search or quote, when the last click on the item was for it.
function Up.quote(r)
  local b = ns.auctionTrade.buying and ns.auctionTrade.buying[r.id]
  return b and b.deal.upgrade and b.deal.rowKey == r.key and b or nil
end
-- In your hands already: "mail" (bought this session), "bags", else nil.
function Up.have(c, r)
  if boughtNow[c.key .. "/" .. r.key] then return "mail" end
  if c.me and not r.suffix and (tonumber(ns.itemCount(r.id)) or 0) > 0 then return "bags" end
end
-- Who has this very piece already, free to use or mail on: "in your bags already", "Ann has one in the
-- bank"; nil when nobody does.
local HELD = { { "bags", "in bags" }, { "bank", "in the bank" }, { "mail", "in the mail" } }
function Up.held(c, r)
  if Up.have(c, r) == "bags" then return "in your bags already" end
  local Bl = ns.belongings
  if not Bl then return end
  local function at(o)
    for _, p in ipairs(HELD) do
      local items = Bl.items(o, p[1])
      if items.byID[r.id] then
        for _, e in ipairs(items) do
          if e.id == r.id and e.suffix == (r.suffix or 0) and (not e.bound or o.key == c.key) then return p[2] end
        end
      end
    end
  end
  local where = at(c)
  if where then return (c.me and "you have one " or "has one ") .. where .. " already" end
  for _, o in ipairs(Up.characters()) do
    where = o.key ~= c.key and at(o)
    if where then return (o.me and "you have" or ns.characters.shown(o.name) .. " has") .. " one " .. where end
  end
end
-- The button: label, style, and what a click does ("check", "buy", "wait", nil).
function Up.action(c, r)
  if Up.have(c, r) == "mail" then return "In the mail", "ghost", nil end
  local T = ns.auctionTrade
  local b = Up.quote(r)
  if not b then return "Check", "gold", "check" end
  local label = T.dealLabel(r.id)
  if b.stage == "ready" or b.stage == "confirm" then
    if T.quoteStale(r.id) then return label, "gold", "check" end
    return b.stage == "ready" and ("Buy " .. ns.money(b.total)) or label, "emerald", "buy"
  end
  if b.stage == "none" then return b.why == "no answer" and label or "None left", "ghost", "check" end
  return label, "ghost", "wait"
end
function Up.click(c, r)
  local _, _, what = Up.action(c, r)
  if what == "buy" then return ns.auctionTrade.buy(r.id) end
  if what == "check" then return ns.auctionTrade.check(deal(c, r)) end
end
-- A search came back: nothing listed any more, or the price it has now.
function Up.checked(d, cheapest)
  Up.changes = (Up.changes or 0) + 1
  gone[d.rowKey] = not cheapest and now() or nil
  for _, res in pairs(results) do
    for _, r in ipairs(res.rows) do
      if r.key == d.rowKey and cheapest then
        r.price, r.at = cheapest, now()
        r.value = (r.percent or r.delta) / math.max(1, cheapest / 10000)
      end
    end
  end
end
function Up.bought(d)
  local who = d.forWho
  Up.changes = (Up.changes or 0) + 1
  for _, c in ipairs(Up.characters()) do
    if (who and c.name == who and not c.me) or (not who and c.me) then
      local res, row = results[c.key], nil
      for _, r in ipairs(res and res.rows or {}) do if r.key == d.rowKey then row = r end end
      boughtNow[c.key .. "/" .. d.rowKey] = { who = c.key, row = row, sig = res and res.sig }
    end
  end
end

-- The header's Check prices: the rows on top, by name.
function Up.recheck(c, opts, n)
  local names, seen = {}, {}
  for _, r in ipairs(Up.rows(c, opts) or {}) do
    local it = ns.auction.store().items[r.id]
    local name = it and it.name or r.name
    if name and not seen[name] then seen[name] = true; names[#names + 1] = name end
    if #names >= (n or 20) then break end
  end
  return ns.auction.searchNames(names, true)
end

function ns.auctionUpgradesDebugLines()
  local lines = { "upgrades: " .. #Up.characters() .. " characters here, " .. (Up.slices or 0) .. " slices" .. (job and ", rating now" or "") }
  for key, r in pairs(results) do
    lines[#lines + 1] = "  " .. ns.plain(key) .. ": " .. #r.rows .. " upgrades of " .. r.info.listed .. " listed, "
      .. r.info.unknown .. " without their bonus, " .. r.info.waiting .. " loading"
  end
  return lines
end
