-- AuctionShop.lua: the crafting shopping list (ns.auctionShop, Sp). What your profession routes
-- (Professions.lua's ns.profShopping) still need to your cap or to 300, plus any recipe or item you
-- add (RecipeData.lua: every recipe the game knows), less what your bags, bank and other characters
-- on this realm hold, with auction prices and totals. Buying goes through AuctionTrade.lua's deal
-- flow (kind "shop"): one click searches the listings, the next buys (a commodity asks once more to
-- confirm the server's total). Every purchase is a click; nothing buys by itself.
local _, ns = ...
local Q = ns.quests
local try = Q.try

local Sp = {}
ns.auctionShop = Sp

local function A() return ns.auction end
local function T() return ns.auctionTrade end
local function has(t, name) return type(t) == "table" and type(t[name]) == "function" end
local function stamp() return tonumber(time and time()) or 0 end

-- The most to pay over an item's cheapest listing now ("Pay up to"); 0 = no cap.
Sp.PAYS = { { "+10%", 10 }, { "+25%", 25 }, { "+50%", 50 }, { "Any", 0 } }
Sp.MAX_UNIT = 2 ^ 31 -- "any price": no copper limit
Sp.DEPTH = 3         -- parts made from parts, at most this deep
Sp.LIST_MAX = 40     -- custom entries kept

-- Reagents vendors sell (supply vendors in every capital): the list says so and doesn't buy them here.
Sp.VENDOR_SOLD = {}
for _, n in ipairs({ "Empty Vial", "Leaded Vial", "Crystal Vial", "Imbued Vial", "Coarse Thread", "Fine Thread",
  "Silken Thread", "Heavy Silken Thread", "Rune Thread", "Gray Dye", "Blue Dye", "Red Dye", "Green Dye", "Yellow Dye",
  "Black Dye", "Purple Dye", "Orange Dye", "Pink Dye", "Salt", "Weak Flux", "Strong Flux", "Simple Flour", "Mild Spices",
  "Hot Spices", "Soothing Spices", "Refreshing Spring Water", "Ice Cold Milk", "Copper Rod", "Silver Rod", "Golden Rod",
  "Simple Wood", "Blacksmith Hammer", "Arclight Spanner", "Mining Pick", "Skinning Knife", "Fishing Pole",
  "Fine Leather Thread", "Coal", "Bleach", "Spool of Light Chartreuse Silk Thread", "Holy Spices", "Bottle of Pinot Noir",
  "Star's Tears", "Stormwind Seasoning Herbs", "Rhapsody Malt" }) do Sp.VENDOR_SOLD[n] = true end

local function db()
  local d = ns.db()
  if type(d.shopList) ~= "table" then d.shopList = {} end
  return d
end

function Sp.pay()
  local v = ns.db().shopPay
  for _, e in ipairs(Sp.PAYS) do if e[2] == v then return e end end
  return Sp.PAYS[2]
end
function Sp.setPay(v) ns.db().shopPay = v; T().refresh() end
function Sp.countBank() return not ns.db().shopNoBank end
function Sp.countAlts() return not ns.db().shopNoAlts end
function Sp.makeParts() return not ns.db().shopNoParts end

----------------------------------------------------------------------------
-- Recipes
----------------------------------------------------------------------------

local idx
local function index()
  if idx then return idx end
  idx = { byName = {}, byProduct = {}, mats = {} }
  for _, r in ipairs(ns.recipeBook or {}) do
    local k = r.name:lower()
    idx.byName[k] = idx.byName[k] or r
    if r.makes > 0 then
      idx.byProduct[r.prof] = idx.byProduct[r.prof] or {}
      -- the plain recipe first (Smelt Copper over a transmute that also makes the bar)
      if not idx.byProduct[r.prof][r.product] then idx.byProduct[r.prof][r.product] = r end
    end
    for _, m in ipairs(r.mats) do idx.mats[m[1]] = true end
  end
  for _, key in ipairs(ns.PROF_ORDER or {}) do
    local P = ns.P and ns.P[key]
    for _, s in ipairs((P and P.steps) or {}) do
      for _, m in ipairs(s.mats or {}) do idx.mats[m[1]] = true end
    end
  end
  return idx
end
function Sp.recipe(name) return type(name) == "string" and index().byName[name:lower()] or nil end

-- Recipes whose name (or product) holds text, exact matches first: up to n.
function Sp.find(text, n)
  local out = {}
  if type(text) ~= "string" then return out end
  text = text:gsub("^%s+", ""):gsub("%s+$", "")
  -- a pasted item link: its name
  text = ns.enItem(text:match("%[(.-)%]") or text, text:match("item:(%d+)"))
  if #text < 2 then return out end
  local low, exact = text:lower(), {}
  for _, r in ipairs(ns.recipeBook or {}) do
    local name, product = r.name:lower(), r.product:lower()
    if name == low or product == low then exact[#exact + 1] = r
    elseif name:find(low, 1, true) or product:find(low, 1, true)
      or (not ns.english and ns.localSpell(r.name):lower():find(low, 1, true)) then out[#out + 1] = r end
  end
  table.sort(out, function(a, b) if a.yellow ~= b.yellow then return a.yellow < b.yellow end; return a.name < b.name end)
  for i = #exact, 1, -1 do table.insert(out, 1, exact[i]) end
  while #out > (n or 8) do table.remove(out) end
  return out
end

local function profName(key)
  local P = ns.P and ns.P[key]
  if P then return P.name end
  return (key or ""):sub(1, 1) .. (key or ""):sub(2):lower():gsub("_(%a)", function(c) return " " .. c:upper() end)
end
Sp.profName = profName

----------------------------------------------------------------------------
-- Your list: recipes (crafts) and plain items (to buy as they are)
----------------------------------------------------------------------------

function Sp.list() return db().shopList end

-- Adds text: an exact recipe name (or product) as that many crafts, else an item to buy. Returns
-- ok, what was added (for chat).
function Sp.add(textIn, n, asItem)
  n = math.max(1, math.min(999, math.floor(tonumber(n) or 1)))
  if type(textIn) ~= "string" then return false, "Type a recipe or item name." end
  local name = (textIn:match("%[(.-)%]") or textIn):gsub("^%s+", ""):gsub("%s+$", "")
  if name == "" then return false, "Type a recipe or item name." end
  local list = Sp.list()
  -- a recipe's own name; a product's name only when you know that profession (else it's the item:
  -- "Copper Bar" is a smelt for a miner, a bar to buy for a blacksmith)
  local r = not asItem and (Sp.recipe(name) or (not ns.english and Sp.recipe(ns.enSpell(name))))
  name = ns.enItem(name, textIn:match("item:(%d+)"))
  if not r and not asItem then
    local known = {}
    for _, p in ipairs(Sp.learned()) do known[p.key] = true end
    for _, c in ipairs(Sp.find(name, 20)) do
      if not r and c.product:lower() == name:lower() and known[c.prof] then r = c end
    end
  end
  local entry = r and { kind = "recipe", name = r.name, prof = r.prof, n = n } or { kind = "item", name = Q.plain(name), n = n }
  for _, e in ipairs(list) do
    if e.kind == entry.kind and e.name:lower() == entry.name:lower() and (e.prof == entry.prof) then
      e.n = math.min(999, e.n + n)
      T().refresh()
      return true, e
    end
  end
  if #list >= Sp.LIST_MAX then return false, "Your list is full (" .. Sp.LIST_MAX .. "): remove something first." end
  list[#list + 1] = entry
  T().refresh()
  return true, entry
end
function Sp.remove(i) table.remove(Sp.list(), i); T().refresh() end
function Sp.setCount(i, n)
  local e = Sp.list()[i]
  if not e then return end
  e.n = math.max(1, math.min(999, math.floor(tonumber(n) or e.n)))
  T().refresh()
end
function Sp.clear() db().shopList = {}; T().refresh() end

----------------------------------------------------------------------------
-- What you hold: bags, bank, and the other characters on this realm (as they were last seen)
----------------------------------------------------------------------------

local function realm()
  local ok, r = pcall(GetRealmName)
  return ok and type(r) == "string" and r ~= "" and r or "?"
end
local function me() return T() and T().charKey and T().charKey() or "?" end
local function stockStore()
  local d = ns.db()
  if type(d.shopStock) ~= "table" then d.shopStock = {} end
  local r = realm()
  if type(d.shopStock[r]) ~= "table" then d.shopStock[r] = {} end
  return d.shopStock[r]
end

local function count(name, bank) return ns.itemCount(name, bank) end
function Sp.bags(name) return count(name) or 0 end
function Sp.bank(name)
  local all, bags = count(name, true), count(name)
  return all and bags and math.max(0, all - bags) or 0
end

-- Bought and on the way: an auction you win goes to your mailbox, so the bags don't show it yet
-- (Michael, 2026-12-03: after buying 61 Mageroyal the row asked for 61 more). Each Codex buy is kept
-- as { n, base (bags and bank then), at }; what's still on the way = n less what your bags and bank
-- gained since, and the entry goes once it all arrived or after 30 days (when auction mail returns).
Sp.MAIL_DAYS = 30
local function mailStore()
  local d = ns.db()
  if type(d.shopMail) ~= "table" then d.shopMail = {} end
  local k = realm() .. "/" .. me()
  if type(d.shopMail[k]) ~= "table" then d.shopMail[k] = {} end
  return d.shopMail[k]
end
local function heldHere(name) return Sp.bags(name) + (count(name, true) and Sp.bank(name) or 0) end
function Sp.onWay(name)
  local store = mailStore()
  local e = store[name]
  if type(e) ~= "table" then return 0 end
  local now = time and time() or 0
  local left = (tonumber(e.n) or 0) - math.max(0, heldHere(name) - (tonumber(e.base) or 0))
  if left <= 0 or now - (tonumber(e.at) or 0) > Sp.MAIL_DAYS * 86400 then store[name] = nil; return 0 end
  return left
end
function Sp.noteBought(name, qty)
  if not name or (tonumber(qty) or 0) <= 0 then return end
  local store, now = mailStore(), time and time() or 0
  local left = Sp.onWay(name)
  -- a buy on top of one still on the way: the base stays, the count grows
  local e = store[name]
  if e then e.n, e.at = left + qty + math.max(0, heldHere(name) - e.base), now
  else store[name] = { n = qty, base = heldHere(name), at = now } end
end

-- Other characters: { total, { "Name 12", ... } }.
function Sp.alts(name)
  local total, who = 0, {}
  for char, rec in pairs(stockStore()) do
    if char ~= me() and type(rec) == "table" and type(rec.items) == "table" then
      local n = tonumber(rec.items[name]) or 0
      if n > 0 then total = total + n; who[#who + 1] = char .. " " .. n end
    end
  end
  table.sort(who)
  return total, who
end

-- Your bags and bank by material name, for the other characters' lists (only reagents any recipe
-- or route uses, plus your list's items). Every recipe material is several hundred item counts with
-- the bank: asked Sp.STOCK_CHUNK a frame (it ran 3 s after every loot as one 9 ms frame, 2026-12-10),
-- and after bag changes at most every Sp.STOCK_GAP s (bank and skill changes and a purchase at once).
Sp.STOCK_CHUNK, Sp.STOCK_GAP = 40, 60
local stockRun, stockAt = nil, nil
function Sp.recordStock(now_)
  if not ns.itemCountAPI() then return end
  local names, seen = {}, {}
  for name in pairs(index().mats) do names[#names + 1] = name; seen[name] = true end
  for _, e in ipairs(Sp.list()) do
    if e.kind == "item" and not seen[e.name] then names[#names + 1] = e.name; seen[e.name] = true end
  end
  local run = { i = 0, items = {} }
  stockRun, stockAt = run, (GetTime and GetTime()) or 0
  local function step()
    if stockRun ~= run then return end
    local stop = now_ and #names or math.min(#names, run.i + Sp.STOCK_CHUNK)
    for k = run.i + 1, stop do
      local n = count(names[k], true)
      if n and n > 0 then run.items[names[k]] = n end
    end
    run.i = stop
    if stop < #names then ns.after(0, step); return end
    stockRun = nil
    stockStore()[me()] = { at = stamp(), items = run.items }
  end
  if now_ or not ns.after then now_ = true end
  step()
end
-- When the next stock reading is due after a bag change: s from now.
function Sp.stockDelay()
  local t = (GetTime and GetTime()) or 0
  return math.max(3, Sp.STOCK_GAP - (t - (stockAt or -math.huge)))
end

----------------------------------------------------------------------------
-- The shopping list
----------------------------------------------------------------------------

-- Professions with a route you have learned: { { key, name, skill, cap } }.
function Sp.learned()
  local out = {}
  if not (ns.profSkillSnapshot and ns.P) then return out end
  local snap = ns.profSkillSnapshot()
  for _, key in ipairs(ns.PROF_ORDER or {}) do
    local P, r = ns.P[key], snap[key]
    if P and r and r.rank and P.steps and P.steps[1] and P.steps[1].mats then
      out[#out + 1] = { key = key, name = P.name, skill = r.rank, cap = r.cap }
    end
  end
  return out
end

-- Where "To your cap" stops for a profession: limit, "cap"/"next" (nil = 300).
function Sp.capFor(p)
  if ns.profShopLimit then return ns.profShopLimit(p.key, p.skill, p.cap) end
end

-- How far the list shops: "cap" (your cap, or the next once you're at it), 300, "skill" (a skill you
-- pick, db.shopSkill) or "budget" (as far as db.shopBudget gets one profession at today's prices).
Sp.BUDGETS = { { "1g", 10000 }, { "5g", 50000 }, { "10g", 100000 }, { "25g", 250000 }, { "50g", 500000 }, { "100g", 1000000 } }
function Sp.mode()
  local v = ns.db().shopTo
  if v == 300 or v == "skill" or v == "budget" then return v end
  return "cap"
end
function Sp.setMode(v) ns.db().shopTo = v ~= "cap" and v or nil end
function Sp.skillTarget() return math.max(2, math.min(300, math.floor(tonumber(ns.db().shopSkill) or 150))) end
function Sp.setSkillTarget(n) ns.db().shopSkill = math.max(2, math.min(300, math.floor(tonumber(n) or 150))) end
function Sp.budget() return math.max(100, math.floor(tonumber(ns.db().shopBudget) or 50000)) end
function Sp.setBudget(c) ns.db().shopBudget = math.max(100, math.floor(tonumber(c) or 50000)) end

-- Items you untick: left out of the totals and of buying (you'll farm or get them yourself).
function Sp.skipped(name) local k = ns.db().shopSkip; return type(k) == "table" and k[name] and true or false end
function Sp.toggleSkip(name)
  local d = ns.db()
  if type(d.shopSkip) ~= "table" then d.shopSkip = {} end
  d.shopSkip[name] = not d.shopSkip[name] or nil
  T().refresh()
end

local function held(name)
  return Sp.bags(name) + (Sp.countBank() and Sp.bank(name) or 0) + (Sp.countAlts() and (Sp.alts(name)) or 0) + Sp.onWay(name)
end

-- What reaching upto costs for a profession route at today's cheapest prices, less what you hold
-- and the items you untick: cost, unpriced (items without a price, not counted), vendor items.
-- cache (optional) keeps the readings of one draw.
function Sp.costTo(p, upto, cache)
  local key = p.key .. ":" .. tostring(upto)
  if cache and cache[key] then return unpack(cache[key]) end
  local cost, unpriced, vendor = 0, 0, 0
  local AU = A()
  if ns.profShopping then
    for _, m in ipairs(ns.profShopping(p.key, p.skill, p.cap, upto)) do
      local buy = math.max(0, m[2] - held(m[1]))
      if buy > 0 and not Sp.skipped(m[1]) then
        if Sp.VENDOR_SOLD[m[1]] then vendor = vendor + 1
        else
          local id = AU and AU.idFor(m[1])
          local pr = id and AU.price(id)
          local unit = pr and (tonumber(pr.n) or 0) > 0 and tonumber(pr.low) or nil
          if unit then cost = cost + unit * buy else unpriced = unpriced + 1 end
        end
      end
    end
  end
  if cache then cache[key] = { cost, unpriced, vendor } end
  return cost, unpriced, vendor
end

-- The highest skill a budget reaches for a profession (nil when not one point), and its cost.
function Sp.budgetReach(p, budget, cache)
  budget = budget or Sp.budget()
  local lo, hi = p.skill, 300
  if lo >= 300 then return nil, 0 end
  local best, bestCost
  -- costs only climb with the target: halve the range until it's found
  while lo < hi do
    local mid = math.floor((lo + hi + 1) / 2)
    local c = Sp.costTo(p, mid, cache)
    if c <= budget then lo, best, bestCost = mid, mid, c else hi = mid - 1 end
  end
  return best, bestCost
end

-- The skill the list shops to for a profession (nil = 300).
function Sp.targetFor(p, mode, cache)
  mode = mode or Sp.mode()
  if mode == 300 then return nil end
  if mode == "skill" then
    local t = math.max(p.skill + 1, Sp.skillTarget())
    return t < 300 and t or nil
  end
  if mode == "budget" then
    local reach = Sp.budgetReach(p, nil, cache)
    return reach or p.skill
  end
  return Sp.capFor(p)
end

-- What a route buys to reach upto: name -> count, after what you hold and leaving out unticked
-- items (vendor items included, marked by Sp.VENDOR_SOLD).
function Sp.buyTo(p, upto, cache)
  local key = "buy:" .. p.key .. ":" .. tostring(upto)
  if cache and cache[key] then return cache[key] end
  local out = {}
  if ns.profShopping then
    for _, m in ipairs(ns.profShopping(p.key, p.skill, p.cap, upto)) do
      local buy = math.max(0, m[2] - held(m[1]))
      if buy > 0 and not Sp.skipped(m[1]) then out[m[1]] = (out[m[1]] or 0) + buy end
    end
  end
  if cache then cache[key] = out end
  return out
end

-- The route's steps from your skill: { from, to, name, crafts, cost (this step), cum (to its end),
-- unpriced, within (inside the target), items = { { name, n, vendor } } (what this step adds to
-- the list, most first), all = the same for the whole list to its end }.
function Sp.steps(p, upto, cache)
  local out = {}
  local P = ns.P and ns.P[p.key]
  if not P then return out end
  local before, prevBuy = 0, {}
  local function sorted(map)
    local list = {}
    for name, n in pairs(map) do list[#list + 1] = { name = name, n = n, vendor = Sp.VENDOR_SOLD[name] or false } end
    table.sort(list, function(a, b)
      if a.vendor ~= b.vendor then return not a.vendor end
      if a.n ~= b.n then return a.n > b.n end
      return a.name < b.name
    end)
    return list
  end
  for _, st in ipairs(P.steps) do
    if st.to > p.skill and st.mats then
      local cum, unpriced = Sp.costTo(p, st.to, cache)
      local buy = Sp.buyTo(p, st.to, cache)
      local add = {}
      for name, n in pairs(buy) do
        local d = n - (prevBuy[name] or 0)
        if d > 0 then add[name] = d end
      end
      out[#out + 1] = { from = math.max(st.from, p.skill), to = st.to, name = st.name, crafts = ns.craftsLeft(st, p.skill),
        cost = math.max(0, cum - before), cum = cum, unpriced = unpriced, within = st.from < (upto or 300),
        items = sorted(add), all = sorted(buy) }
      before, prevBuy = cum, buy
    end
  end
  return out
end

-- "27 Peacebloom, 27 Empty Vial and 2 more" for a list of { name, n }.
function Sp.itemsText(items, most)
  most = most or 3
  local parts = {}
  for i, it in ipairs(items) do
    if i > most then break end
    parts[#parts + 1] = it.n .. " " .. it.name
  end
  local text = table.concat(parts, ", ")
  if #items > most then text = text .. " and " .. (#items - most) .. " more" end
  return text
end

-- Recipes to suggest while the add box is empty: for each profession you know, the recipes that
-- turn yellow just above your skill (not the route's own steps), up to n.
function Sp.ideas(n)
  n = n or 4
  local out, onRoute = {}, {}
  local learned = Sp.learned()
  for _, p in ipairs(learned) do
    local P = ns.P and ns.P[p.key]
    for _, st in ipairs((P and P.steps) or {}) do onRoute[st.name] = true end
  end
  for _, p in ipairs(learned) do
    local picks = {}
    for _, r in ipairs(ns.recipeBook or {}) do
      if r.prof == p.key and r.yellow >= p.skill - 10 and r.yellow <= p.skill + 25 and not onRoute[r.name] and r.makes > 0 then
        picks[#picks + 1] = r
      end
    end
    table.sort(picks, function(a, b) if a.yellow ~= b.yellow then return a.yellow < b.yellow end; return a.name < b.name end)
    for i = 1, math.min(2, #picks) do out[#out + 1] = picks[i] end
  end
  while #out > n do table.remove(out) end
  return out
end

-- The sources the page offers: "all" (every learned route and your list), each learned
-- profession, "mine" (your list).
function Sp.sources()
  local out = { { key = "all", label = "Everything" } }
  for _, p in ipairs(Sp.learned()) do out[#out + 1] = { key = p.key, label = p.name, prof = p } end
  out[#out + 1] = { key = "mine", label = "My list (" .. #Sp.list() .. ")" }
  return out
end

-- Rows: { name, need, bags, bank, alts, altWho, have, buy, vendor, id, price, cost, quote, for = { labels }, via }
-- to (route): "cap" or 300.
function Sp.rows(source, to, cache)
  local byName, rows = {}, {}
  local function add(name, n, label, via)
    if n <= 0 then return end
    local r = byName[name]
    if not r then
      r = { name = name, need = 0, forList = {}, forSeen = {} }
      byName[name], rows[#rows + 1] = r, r
    end
    r.need = r.need + n
    if label and not r.forSeen[label] then r.forSeen[label] = true; r.forList[#r.forList + 1] = label end
    if via then r.via = via end
  end
  -- held amounts are used up once across every source
  local used = {}
  local function haveLeft(name)
    local have = Sp.bags(name) + (Sp.countBank() and Sp.bank(name) or 0) + Sp.onWay(name)
    return math.max(0, have - (used[name] or 0))
  end
  local learned = Sp.learned()
  local known = {}
  for _, p in ipairs(learned) do known[p.key] = true end
  local all = source == "all"
  -- the routes
  for _, p in ipairs(ns.profShopping and learned or {}) do
    if all or source == p.key then
      local upto
      if to == 300 then upto = nil elseif to == "cap" then upto = Sp.capFor(p) else upto = Sp.targetFor(p, nil, cache) end
      local label = p.name .. " to " .. (upto or 300)
      for _, m in ipairs(ns.profShopping(p.key, p.skill, p.cap, upto)) do
        add(m[1], m[2], label, m.via and m.via.part)
      end
    end
  end
  -- your list: recipes become their materials (parts you can make become theirs, when that's on)
  local function expand(r, crafts, label, depth)
    for _, m in ipairs(r.mats) do
      local need = crafts * m[2]
      local sub
      if Sp.makeParts() and depth < Sp.DEPTH and not Sp.VENDOR_SOLD[m[1]] then
        sub = index().byProduct[r.prof] and index().byProduct[r.prof][m[1]]
        if not sub then
          for prof in pairs(known) do
            local s = index().byProduct[prof] and index().byProduct[prof][m[1]]
            if s and not sub then sub = s end
          end
        end
        if sub == r then sub = nil end
      end
      if sub then
        local take = math.min(haveLeft(m[1]), need)
        used[m[1]] = (used[m[1]] or 0) + take
        local rest = need - take
        if rest > 0 then expand(sub, math.ceil(rest / math.max(1, sub.makes)), label, depth + 1) end
      else
        add(m[1], need, label)
      end
    end
  end
  if all or source == "mine" then
    for _, e in ipairs(Sp.list()) do
      if e.kind == "recipe" then
        local r = Sp.recipe(e.name)
        if r then expand(r, e.n, e.n .. " x " .. e.name, 0) end
      else
        add(e.name, e.n, "your list")
      end
    end
  end
  -- held, to buy, prices
  local AU = A()
  for _, r in ipairs(rows) do
    r.bags = math.max(0, Sp.bags(r.name) - (used[r.name] or 0))
    r.bank = Sp.countBank() and Sp.bank(r.name) or 0
    if Sp.bags(r.name) < (used[r.name] or 0) then r.bank = math.max(0, r.bank - ((used[r.name] or 0) - Sp.bags(r.name))) end
    if Sp.countAlts() then r.alts, r.altWho = Sp.alts(r.name) else r.alts, r.altWho = 0, {} end
    r.mail = Sp.onWay(r.name)
    r.have = r.bags + r.bank + r.alts + r.mail
    r.buy = math.max(0, r.need - r.have)
    r.vendor = Sp.VENDOR_SOLD[r.name] or false
    r.id = AU and AU.idFor(r.name)
    local p = r.id and AU.price(r.id)
    r.price = p and (tonumber(p.n) or 0) > 0 and tonumber(p.low) or nil
    r.usual = p and (tonumber(p.usual) or tonumber(p.low)) or nil
    r.cost = r.price and r.price * r.buy or nil
    r.quote = r.id and Sp.quote(r.id)
    r.skip = Sp.skipped(r.name)
    r.forText = table.concat(r.forList, ", ")
    r.forSeen = nil
  end
  table.sort(rows, function(a, b)
    if a.skip ~= b.skip then return not a.skip end
    if (a.buy > 0) ~= (b.buy > 0) then return a.buy > 0 end
    if a.vendor ~= b.vendor then return not a.vendor end
    local ca, cb = a.cost or -1, b.cost or -1
    if ca ~= cb then return ca > cb end
    return a.name < b.name
  end)
  return rows
end

-- Totals: { items (rows to buy here), units, cost (at the cheapest listing), unpriced, vendor, done }.
function Sp.totals(rows)
  local t = { items = 0, units = 0, cost = 0, unpriced = 0, vendor = 0, vendorUnits = 0, done = 0 }
  for _, r in ipairs(rows) do
    if r.skip then t.skipped = (t.skipped or 0) + 1
    elseif r.buy <= 0 then t.done = t.done + 1
    elseif r.vendor then t.vendor, t.vendorUnits = t.vendor + 1, t.vendorUnits + r.buy
    else
      t.items, t.units = t.items + 1, t.units + r.buy
      if r.cost then t.cost = t.cost + r.cost else t.unpriced = t.unpriced + 1 end
    end
  end
  return t
end

----------------------------------------------------------------------------
-- Buying (AuctionTrade.lua's flow, kind "shop")
----------------------------------------------------------------------------

-- The most to pay for one: today's market (the cheapest listing of the latest scan or search, else
-- the usual price) plus "Pay up to", so a big order never climbs far up the listings; no cap
-- without a known price or with Any price. Michael, 2026-12-03: the usual price lagged the market
-- (Mageroyal usually 38c, 79c now) and every row said "Over your max".
function Sp.limit(row)
  local pct = Sp.pay()[2]
  local base = row.price or row.usual
  if pct == 0 or not base then return Sp.MAX_UNIT end
  return math.ceil(base * (100 + pct) / 100)
end

function Sp.deal(row)
  local lim = Sp.limit(row)
  return { id = row.id, name = row.name, kind = "shop", want = row.buy, worth = lim, maxUnit = lim, low = row.price or lim, vendor = 0 }
end

-- The live quote for an item from the shopping list (nil when its search isn't ours).
function Sp.quote(id)
  local b = T() and T().buying and T().buying[id]
  if b and b.deal and b.deal.kind == "shop" then return b end
end

-- The button for a row: label, style, what a click does ("search", "check", "buy", "wait", nil).
function Sp.action(row)
  if row.skip then return "Not buying", "ghost", nil end
  if row.buy <= 0 then return (row.mail or 0) > 0 and "In the mail" or "Got them", "ghost", nil end
  if row.vendor then return "Vendor", "ghost", nil end
  if not A().isOpen() then return "Open the AH", "ghost", nil end
  if not row.id then return "Find price", "gold", "search" end
  local b = Sp.quote(row.id)
  if not b then return "Find " .. row.buy, "gold", "check" end
  if b.stage == "search" then return "Looking...", "ghost", "wait" end
  if b.stage == "pricing" then return "Getting price...", "ghost", "wait" end
  if b.stage == "buying" or b.stage == "buyingItem" then return "Buying...", "ghost", "wait" end
  if (b.stage == "ready" or b.stage == "confirm") and T().quoteStale(row.id) then return "Check again", "gold", "check" end
  if b.stage == "ready" then return "Buy " .. b.qty .. " for " .. ns.money(b.total), "emerald", "buy" end
  if b.stage == "confirm" then return "Confirm " .. ns.money(b.total), "emerald", "buy" end
  if b.nextListing then
    -- the search has filed today's price since: check again at that market
    if Sp.limit(row) >= b.nextListing then return "Find " .. row.buy, "gold", "check" end
    return "Over " .. ns.money(Sp.limit(row)) .. " max", "danger", "check"
  end
  return "None listed", "ghost", "check"
end

-- One click on a row.
function Sp.click(row)
  local _, _, what = Sp.action(row)
  if what == "search" then
    if A().searchNow(row.name) then ns.sayAs("auction", "Searching " .. Q.plain(row.name) .. "...") end
  elseif what == "check" then
    T().check(Sp.deal(row))
  elseif what == "buy" then
    local b = Sp.quote(row.id)
    -- the list may need fewer since the search (bags filled): cap a commodity to what's left
    if b and b.stage == "ready" and b.commodity and b.qty > row.buy and row.buy > 0 then
      T().setDealQty(row.id, row.buy)
    end
    T().buy(row.id)
  end
end

-- The row the Buy next button acts on: a quote to confirm, then one ready to buy, then the
-- most valuable unchecked row. Returns row, label.
function Sp.nextRow(rows)
  local best, bestRank
  for _, r in ipairs(rows) do
    local label, _, what = Sp.action(r)
    local rank = (what == "buy" and label:find("^Confirm") and 1) or (what == "buy" and 2) or (what == "check" and label:find("^Find") and 3) or nil
    if rank and (not bestRank or rank < bestRank) then best, bestRank = r, rank end
  end
  return best, best and (Sp.action(best))
end

-- Searches every row's listings (the page's Check prices): live quotes for up to 25 items, and a
-- name search for items without a price yet. Returns how many.
function Sp.checkAll(rows)
  local deals, names = {}, {}
  for _, r in ipairs(rows) do
    if r.buy > 0 and not r.vendor and not r.skip then
      if r.id then deals[#deals + 1] = Sp.deal(r) else names[#names + 1] = r.name end
    end
  end
  local n = 0
  if #names > 0 then n = n + A().searchNames(names, true) end
  if #deals > 0 then n = n + T().recheckDeals(deals) end
  return n
end

-- AuctionTrade.lua calls this after a shopping-list purchase.
Sp.session = { buys = 0, spent = 0, units = 0 }
function Sp.bought(id, name, qty, total)
  Sp.noteBought(ns.enItem(name or (A().nameOf and A().nameOf(id)), id), qty)
  Sp.session.buys, Sp.session.spent, Sp.session.units = Sp.session.buys + 1, Sp.session.spent + total, Sp.session.units + qty
  ns.after(1, function() Sp.recordStock() end)
end

----------------------------------------------------------------------------
-- Slash: /codex shop [add <recipe or item> [count] | list | clear]
----------------------------------------------------------------------------

function Sp.slash(rest)
  rest = (rest or ""):gsub("^%s+", "")
  local cmd, arg = rest:match("^(%S*)%s*(.-)$")
  cmd = (cmd or ""):lower()
  if cmd == "add" then
    local name, n = arg:match("^(.-)%s+(%d+)$")
    if not name then name = arg end
    local ok, e = Sp.add(name, n)
    if ok then
      ns.sayAs("auction", "Shopping list: " .. e.n .. " x " .. e.name .. (e.kind == "recipe" and (" (" .. profName(e.prof) .. " recipe)") or " (item)") .. ".")
    else ns.sayAs("auction", e) end
  elseif cmd == "clear" then
    Sp.clear()
    ns.sayAs("auction", "Shopping list cleared.")
  else
    local rows = Sp.rows("all")
    local t = Sp.totals(rows)
    ns.sayAs("auction", "Shopping list: " .. t.units .. " to buy across " .. t.items .. " items, about " .. ns.money(t.cost)
      .. (t.unpriced > 0 and (" (" .. t.unpriced .. " without a price)") or "")
      .. (t.vendor > 0 and (", " .. t.vendor .. " from a vendor") or "") .. ". Open the auction house's Shopping tab to buy them.")
    for i = 1, math.min(8, #rows) do
      local r = rows[i]
      if r.buy > 0 then
        ns.sayAs("auction", "  " .. r.buy .. " " .. Q.plain(r.name) .. (r.vendor and " (vendor)" or (r.cost and (", " .. ns.money(r.cost)) or "")))
      end
    end
    ns.sayAs("auction", "Add a recipe or item: /codex shop add <name> [count]")
  end
end

----------------------------------------------------------------------------
-- Events: your stock for other characters' lists; redraws as your skill rises or bags fill
----------------------------------------------------------------------------

local frame, pendingStock
function ns.startAuctionShop()
  if frame then return end
  frame = CreateFrame("Frame")
  for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "SKILL_LINES_CHANGED", "PLAYERBANKSLOTS_CHANGED" }) do
    pcall(frame.RegisterEvent, frame, ev)
  end
  if ns.perfWatch then ns.perfWatch(frame, "AuctionShop.lua") end
  frame:SetScript("OnEvent", function(_, event)
    if not pendingStock then
      pendingStock = true
      local delay = event == "BAG_UPDATE_DELAYED" and Sp.stockDelay() or 3
      ns.after(delay, function() pendingStock = nil; Sp.recordStock() end)
    end
    local P = ns.auctionPanel
    if P and P.shown() and P.page() == "shopping" and (event == "SKILL_LINES_CHANGED" or event == "BAG_UPDATE_DELAYED") then
      T().refresh()
    end
  end)
  ns.after(5, function() Sp.recordStock() end)
end

function ns.auctionShopDebugLines()
  local rows = Sp.rows("all")
  local t = Sp.totals(rows)
  local chars = 0
  for _ in pairs(stockStore()) do chars = chars + 1 end
  return { "shopping list: " .. #(ns.recipeBook or {}) .. " recipes known, " .. #Sp.list() .. " on your list, "
    .. t.items .. " items to buy (" .. t.units .. "), about " .. ns.money(t.cost) .. ", " .. t.unpriced .. " unpriced, "
    .. t.vendor .. " from vendors; stock from " .. chars .. " character(s) on this realm; this session "
    .. Sp.session.buys .. " buys for " .. ns.money(Sp.session.spent) }
end
