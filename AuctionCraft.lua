-- AuctionCraft.lua: Craft for Profit (ns.auctionCraft, CF), read-only.
-- Every recipe of your professions (or all of them) priced the way the crafting window's profit
-- block prices one (CraftProfit.lua's CP.figures: the product's cheapest listing after the 5% cut,
-- or a vendor's price when that's more, against what the materials cost now), ranked by profit,
-- margin or profit a day (profit times the estimated sales a day, Auction.lua's A.volume).
-- Recipes you know are read from your crafting window (charDB.knownRecipes) as you open it.
local _, ns = ...

local CF = {}
ns.auctionCraft = CF
CF.REBUILD = 5 -- seconds between rebuilds while prices keep changing
CF.SCOPES_ALL = "all"
CF.FILTERS = { { "Known", "known", "Recipes your crafting window has shown you." },
  { "Your skill", "skill", "Recipes you know, and any whose skill (when it turns yellow) you have reached." },
  { "Any", "any", "Every recipe of the profession, learned or not: what's worth learning." } }
CF.SORTS = { { "Profit", "profit", "Profit per craft." }, { "Margin", "pct", "Profit against what the materials cost." },
  { "Per day", "day", "Profit per craft times the estimated sales a day: what the market can take." } }

local function try(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2)
end
local function now() return tonumber(time and time()) or 0 end
local function A() return ns.auction end

----------------------------------------------------------------------------
-- Recipes you know: read from the crafting window as it shows them
----------------------------------------------------------------------------

function CF.known()
  local c = ns.charDB()
  if type(c.knownRecipes) ~= "table" then c.knownRecipes = {} end
  return c.knownRecipes
end
function CF.knownCount()
  local n = 0
  for _ in pairs(CF.known()) do n = n + 1 end
  return n
end

-- The window's list (the classic calls, else retail's recipe IDs); returns how many it read.
function CF.readKnown()
  local known, n = CF.known(), 0
  local count = tonumber(try(GetNumTradeSkills))
  if count and count > 0 then
    for i = 1, count do
      local name, kind = try(GetTradeSkillInfo, i)
      if type(name) == "string" and kind ~= "header" and kind ~= "subheader" then
        name = ns.enSpell(name)
        if not known[name] then CF.version = (CF.version or 0) + 1 end
        known[name], n = true, n + 1
      end
    end
  end
  local TS = type(C_TradeSkillUI) == "table" and C_TradeSkillUI
  if n == 0 and TS and type(TS.GetAllRecipeIDs) == "function" and type(TS.GetRecipeInfo) == "function" then
    local ids = try(TS.GetAllRecipeIDs)
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
      local info = try(TS.GetRecipeInfo, id)
      if type(info) == "table" and info.learned and type(info.name) == "string" then
        local name = ns.enSpell(info.name, id)
        if not known[name] then CF.version = (CF.version or 0) + 1 end
        known[name], n = true, n + 1
      end
    end
  end
  return n
end
local lastRead = 0
-- CraftProfit.lua's ticker calls this while a crafting window shows (every 5 s at most).
function CF.readKnownSoon()
  local t = tonumber(GetTime and GetTime()) or now()
  if t - lastRead < 5 then return end
  lastRead = t
  pcall(CF.readKnown)
end

----------------------------------------------------------------------------
-- The list
----------------------------------------------------------------------------

-- Crafting professions you have: { { key, name, skill } } (the recipe book's keys).
function CF.mine()
  local out, have = {}, {}
  for _, r in ipairs(ns.recipeBook or {}) do have[r.prof] = true end
  local snap = ns.profSkillSnapshot and ns.profSkillSnapshot() or {}
  for _, key in ipairs(ns.PROF_ORDER or {}) do
    local s = snap[key]
    if have[key] and s and s.rank then
      local P = ns.P and ns.P[key]
      out[#out + 1] = { key = key, name = P and P.name or key, skill = s.rank }
    end
  end
  return out
end
local function profName(key)
  local P = ns.P and ns.P[key]
  if P and P.name then return P.name end
  return (key:sub(1, 1) .. key:sub(2):lower()):gsub("_(%a)", function(c) return " " .. c:upper() end)
end
CF.profName = profName

-- A recipe book entry as CraftProfit.lua's figures read it.
local function recFor(r)
  local product = r.product
  local pid = type(product) == "string" and tonumber(product:match("^item (%d+)$"))
  local rec = { name = r.name, made = r.makes > 0 and r.makes or 1, icon = r.icon, mats = {} }
  if pid then
    rec.productID = pid
    rec.product = ns.itemInfo(pid) or (A() and A().nameOf and A().nameOf(pid)) or r.name
  else
    rec.product = product
  end
  for _, m in ipairs(r.mats) do rec.mats[#rec.mats + 1] = { name = m[1], n = m[2] } end
  return rec
end

local cache = {}
-- opts: scope ("mine", "all" or a profession key), filter (known/skill/any), sort (profit/pct/day).
-- -> rows (profitable first by the sort), info { recipes, priced, unpriced, profitable, best, bestDay }
-- Each row: { name, prof, yellow, icon, rec, f (CP.figures), known, reach, productID, vol, perDay }.
function CF.rows(opts)
  opts = opts or {}
  local scope, filter, sort = opts.scope or "mine", opts.filter or "skill", opts.sort or "profit"
  local a = A()
  local version = a and a.version or 0
  local key = table.concat({ scope, filter, sort, tostring(CF.version or 0), tostring(ns.db().shopPay or "") }, "|")
  local t = tonumber(GetTime and GetTime()) or now()
  if cache.key == key and cache.rows and (cache.version == version or t - cache.at < CF.REBUILD) then
    return cache.rows, cache.info
  end
  local CP = ns.craftProfit
  local rows, info = {}, { recipes = 0, priced = 0, unpriced = 0, profitable = 0, unpricedNames = {} }
  if not (CP and CP.figures) then return rows, info end
  local skills = {}
  for _, p in ipairs(CF.mine()) do skills[p.key] = p.skill end
  local known = CF.known()
  for _, r in ipairs(ns.recipeBook or {}) do
    local inScope = (scope == "all") or (scope == "mine" and skills[r.prof]) or scope == r.prof
    if inScope and r.makes > 0 then
      local isKnown = known[r.name] and true or false
      local skill = skills[r.prof]
      local reach = skill and r.yellow <= skill
      local keep = filter == "any" or (filter == "known" and isKnown) or (filter == "skill" and (isKnown or reach))
      if keep then
        info.recipes = info.recipes + 1
        local rec = recFor(r)
        local ok, f = pcall(CP.figures, rec)
        if ok and f and f.profit then
          info.priced = info.priced + 1
          local id = rec.productID or (a and a.idFor and a.idFor(rec.product))
          local vol = id and a and a.volume and a.volume(id)
          local row = { name = r.name, prof = r.prof, yellow = r.yellow, icon = r.icon, rec = rec, f = f, known = isKnown,
            reach = reach, productID = id, vol = vol }
          row.perDay = (vol and f.profit > 0) and math.floor(f.profit * vol / rec.made + 0.5) or nil
          if f.profit > 0 then info.profitable = info.profitable + 1 end
          rows[#rows + 1] = row
        else
          info.unpriced = info.unpriced + 1
          if ok and f then
            if not f.each then info.unpricedNames[#info.unpricedNames + 1] = rec.product end
            for _, m in ipairs(f.missing or {}) do info.unpricedNames[#info.unpricedNames + 1] = m end
          end
        end
      end
    end
  end
  local function val(r)
    if sort == "pct" then return r.f.pct or -math.huge end
    if sort == "day" then return r.perDay or (r.f.profit > 0 and 0 or r.f.profit) end
    return r.f.profit
  end
  table.sort(rows, function(x, y)
    local vx, vy = val(x), val(y)
    if vx ~= vy then return vx > vy end
    if x.f.profit ~= y.f.profit then return x.f.profit > y.f.profit end
    return x.name < y.name
  end)
  for _, r in ipairs(rows) do
    if r.f.profit > 0 and (not info.best or r.f.profit > info.best.f.profit) then info.best = r end
    if r.perDay and (not info.bestDay or r.perDay > info.bestDay.perDay) then info.bestDay = r end
  end
  cache = { key = key, version = version, at = t, rows = rows, info = info }
  return rows, info
end
function CF.forget() cache = {} end

-- Names to search for fresh prices: the products and materials of the first n rows, then what's unpriced.
function CF.searchList(rows, info, n)
  local out, seen = {}, {}
  local function add(name)
    if type(name) == "string" and not seen[name] then seen[name] = true; out[#out + 1] = name end
  end
  for i = 1, math.min(n or 15, #rows) do
    local r = rows[i]
    add(r.rec.product)
    for _, m in ipairs(r.rec.mats) do
      if r.f and r.f.rows then
        for _, fr in ipairs(r.f.rows) do if fr.name == m.name and fr.how ~= "vendor" then add(m.name) end end
      end
    end
  end
  for _, name in ipairs(info and info.unpricedNames or {}) do
    if #out >= 40 then break end
    add(name)
  end
  return out
end

function ns.auctionCraftDebugLines()
  local rows, info = CF.rows({ scope = "mine", filter = "skill", sort = "profit" })
  local best = info.best
  return { "craft for profit: " .. info.recipes .. " recipes in reach, " .. info.priced .. " priced, " .. info.profitable
    .. " profitable" .. (best and (", best " .. ns.plain(best.name) .. " +" .. ns.money(best.f.profit)) or "")
    .. "; " .. CF.knownCount() .. " known recipes seen" }
end
