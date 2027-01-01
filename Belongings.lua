-- Belongings.lua (ns.belongings, Bl): which of your characters has an item. Each character files what
-- its bags, bank, mail and auctions hold (worn gear is in Characters.lua's record), and the Characters
-- page searches them all, a character's sheet shows them, and item tooltips name who has some.
-- db.holdings[realm][name] = { bags, bagsAt, bank, bankAt, mail, mailAt, mailEnds, sale, saleAt }: a place
-- is one string, "id:suffix:count[:b];..." (b = soulbound; suffix = the random "of the ..." bonus), and
-- db.holdingNames["id:suffix"] = quality digit .. name. Read-only: nothing is moved, and the bank and
-- the mailbox are only read while they are open (the client knows nothing of them otherwise).
local _, ns = ...
local try = ns.quests.try
local Ch = ns.characters

local Bl = {}
ns.belongings = Bl

Bl.DELAY, Bl.QUICK = 5, 0.3   -- s from a bag change to the read; while the bank or mailbox is open
Bl.SALE_KEEP = 48 * 3600      -- auctions run two days at most: after that the list is out of date
Bl.PAGE = 20                  -- items a search shows at first
Bl.TIP_NAMES = 3              -- characters named on a tooltip's one line
Bl.PLACES = { "bags", "bank", "mail", "sale", "worn" }
local PLACE_TEXT = { bags = "in bags", bank = "in the bank", mail = "in the mail", sale = "on auction", worn = "worn" }
local PLACE_SHORT = { bags = "bags", bank = "bank", mail = "mail", sale = "auction", worn = "worn" }

local function now() return tonumber(try(time)) or 0 end
local function dict(t, k)
  if type(t[k]) ~= "table" then t[k] = {} end
  return t[k]
end
local function names() return dict(ns.db(), "holdingNames") end
local function record(c)
  local all = ns.db().holdings
  local r = type(all) == "table" and all[c.realm]
  return type(r) == "table" and type(r[c.name]) == "table" and r[c.name] or nil
end
local function mine() return dict(dict(dict(ns.db(), "holdings"), Ch.realm()), Ch.me()) end

----------------------------------------------------------------------------
-- Reading what this character holds
----------------------------------------------------------------------------

-- "item:id:enchant:gem:gem:gem:gem:suffix:..." -> id, suffix (0 = none)
local function parts(link)
  local body = type(link) == "string" and link:match("item:([%-%d:]+)")
  if not body then return tonumber(link), 0 end
  local id, suffix, i = nil, 0, 0
  for v in (body .. ":"):gmatch("(.-):") do
    i = i + 1
    if i == 1 then id = tonumber(v) elseif i == 7 then suffix = tonumber(v) or 0; break end
  end
  return id, suffix
end
Bl.parts = parts

local function note(id, suffix, link, quality)
  local name = type(link) == "string" and link:match("%[(.-)%]")
  if not name or name == "" then return end
  local q = math.max(0, math.min(9, tonumber(quality) or 1))
  names()[id .. ":" .. suffix] = q .. name
end

-- Adds n of an item to a list being read ({ [key] = n, order = { keys } }).
local function put(list, link, id, n, bound, quality)
  local lid, suffix = parts(link)
  id = tonumber(id) or lid
  if not id then return end
  note(id, suffix, link, quality)
  local key = id .. ":" .. suffix .. (bound and ":b" or "")
  if not list[key] then list[key] = 0; list.order[#list.order + 1] = key end
  list[key] = list[key] + (tonumber(n) or 1)
end
local function pack(list)
  local out = {}
  for i, key in ipairs(list.order) do
    local ids, b = key:match("^(%d+:%-?%d+)(.*)$")
    out[i] = ids .. ":" .. list[key] .. b
  end
  return table.concat(out, ";")
end

-- The containers' contents as one string, and how many slots they have; nil without the API.
local function readBags(bags)
  local C = type(C_Container) == "table" and C_Container
  if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return nil end
  local list, slots = { order = {} }, 0
  for _, bag in ipairs(bags) do
    local n = tonumber(try(C.GetContainerNumSlots, bag)) or 0
    slots = slots + n
    for slot = 1, n do
      local info = try(C.GetContainerItemInfo, bag, slot)
      if type(info) == "table" then put(list, info.hyperlink, info.itemID, info.stackCount, info.isBound == true, info.quality) end
    end
  end
  return pack(list), slots
end

-- The inbox: attachments (Cash on Delivery isn't yours yet) and when the first mail with something
-- in it runs out.
local function readMail()
  local count = type(GetInboxNumItems) == "function" and GetInboxNumItems or GetNumInboxItems
  if type(count) ~= "function" or type(GetInboxItem) ~= "function" then return nil end
  local list, ends = { order = {} }, nil
  for i = 1, tonumber((try(count))) or 0 do
    local _, _, _, _, money, cod, days, items = try(GetInboxHeaderInfo, i)
    money, cod, days, items = tonumber(money) or 0, tonumber(cod) or 0, tonumber(days), tonumber(items) or 0
    if cod == 0 and (items > 0 or money > 0) then
      if days then
        local at = now() + math.floor(days * 86400)
        ends = math.min(ends or at, at)
      end
      for a = 1, items > 0 and (tonumber(ATTACHMENTS_MAX_RECEIVE) or 16) or 0 do
        local name, id, _, n, quality = try(GetInboxItem, i, a)
        if name then
          local link = try(GetInboxItemLink, i, a)
          put(list, link or ("item:" .. tostring(id) .. "[" .. name .. "]"), type(id) == "number" and id or nil, n, false, quality)
        end
      end
    end
  end
  return pack(list), ends
end

local bankOpen, bankClosing, mailSeen, mailNew, dirty, saleSeen
function Bl.read(leaving)
  local rec, changed = mine(), false
  local function file(place, text)
    if text == nil then return end
    if rec[place] ~= text then rec[place] = text; changed = true end
    rec[place .. "At"] = now()
  end
  dirty = nil
  local bags = readBags(ns.bagIDs())
  -- not one item, not even a Hearthstone: the client isn't ready (or is closing)
  if bags and bags ~= "" then file("bags", bags) end
  if leaving then return end
  if bankOpen then
    local bank, slots = readBags(ns.bankBagIDs())
    -- on its way shut, an empty answer is the client's, not the bank's
    if bank and slots > 0 and not (bankClosing and bank == "") then file("bank", bank) end
  end
  if mailNew then
    mailNew = nil
    local mail, ends = readMail()
    file("mail", mail)
    if mail then rec.mailEnds = ends end
  end
  local T = ns.auctionTrade
  if T and T.mine and T.mine.at and T.mine.at ~= saleSeen and type(T.mine.list) == "table" then
    local list = { order = {} }
    for _, r in ipairs(T.mine.list) do
      if r.id and not r.sold then put(list, r.link or ("item:" .. r.id .. "[" .. tostring(r.name) .. "]"), r.id, r.qty, false, select(3, ns.itemInfo(r.link or r.id))) end
    end
    saleSeen = T.mine.at -- the session clock, so never what's filed as the time
    file("sale", pack(list))
  end
  for _, slot in ipairs(Ch.GEAR) do -- the names of what you wear, for the others' searches
    local link = try(GetInventoryItemLink, "player", slot)
    local id, suffix = parts(link)
    if id then note(id, suffix, link, try(GetInventoryItemQuality, "player", slot)) end
  end
  if changed then
    Bl.version = (Bl.version or 0) + 1
    if ns.refreshTab then ns.refreshTab("characters") end
  end
end

-- One read for a burst of changes; a sooner one takes the place of a later one.
local due
local function soon(delay)
  local at = (GetTime and GetTime() or 0) + delay
  dirty = true
  if due and due <= at then return end
  due = at
  ns.after(delay, function()
    if due ~= at then return end
    due = nil
    Bl.read()
  end)
end

-- Mail to one of your own characters: what you attached is theirs from now on, so an item on its way
-- isn't lost between the two. Their own mailbox takes over the next time they open it.
local sending
local function myCharacter(to)
  to = type(to) == "string" and to:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
  if to == "" then return end
  local first, n
  local realm = Ch.realm():gsub("[%s%-]", ""):lower()
  for _, c in ipairs(Ch.list({ realm = Ch.realm() })) do
    local name = c.name:lower()
    if to == name or to == name .. "-" .. realm then return not c.me and c or nil end
    if to == name:match("^[^%s%-]+") then first, n = c, (n or 0) + 1 end -- without the surname
  end
  return n == 1 and not first.me and first or nil
end
local function mailSending(to)
  sending = nil
  local c = myCharacter(to)
  if not c or (tonumber((try(GetSendMailCOD))) or 0) > 0 then return end
  local list = { order = {} }
  for i = 1, tonumber(ATTACHMENTS_MAX_SEND) or 12 do
    local name, id, _, n, quality = try(GetSendMailItem, i)
    if name then
      put(list, try(GetSendMailItemLink, i) or ("item:" .. tostring(id) .. "[" .. name .. "]"), type(id) == "number" and id or nil, n, false, quality)
    end
  end
  if #list.order > 0 then sending = { c = c, list = list } end
end
local function mailSent()
  local s = sending
  sending = nil
  if not s then return end
  local rec = dict(dict(dict(ns.db(), "holdings"), s.c.realm), s.c.name)
  local list = { order = {} }
  for _, e in ipairs(Bl.items(s.c, "mail")) do
    local key = e.id .. ":" .. e.suffix .. (e.bound and ":b" or "")
    list[key] = (list[key] or 0) + e.n
    list.order[#list.order + 1] = key
  end
  for _, key in ipairs(s.list.order) do
    if not list[key] then list[key] = 0; list.order[#list.order + 1] = key end
    list[key] = list[key] + s.list[key]
  end
  rec.mail, rec.mailAt = pack(list), now()
  local ends = now() + 30 * 86400
  rec.mailEnds = tonumber(rec.mailEnds) and rec.mailEnds > now() and math.min(rec.mailEnds, ends) or ends
  Bl.version = (Bl.version or 0) + 1
  if ns.refreshTab then ns.refreshTab("characters") end
end

-- Names nobody holds any more go, once a session.
function Bl.tidy()
  local keep = {}
  for _, chars in pairs(type(ns.db().holdings) == "table" and ns.db().holdings or {}) do
    for _, rec in pairs(type(chars) == "table" and chars or {}) do
      for _, place in ipairs(Bl.PLACES) do
        local text = type(rec) == "table" and rec[place]
        if type(text) == "string" then
          for ids in text:gmatch("(%d+:%-?%d+):%d+") do keep[ids] = true end
        end
      end
    end
  end
  for _, c in ipairs(Ch.list()) do
    for _, key in pairs(type(c.rec.gear) == "table" and c.rec.gear or {}) do
      local id, suffix = parts(key)
      if id then keep[id .. ":" .. suffix] = true end
    end
  end
  local all = names()
  for ids in pairs(all) do if not keep[ids] then all[ids] = nil end end
end

----------------------------------------------------------------------------
-- Readers
----------------------------------------------------------------------------

local EMPTY = { byID = {} }
local cache = {}
-- One place of one character: { { id, suffix, n, bound }, ..., byID = { [id] = n } }, kept until its text
-- changes. Worn gear and the auctions' age are looked at here, so every reader agrees.
function Bl.items(c, place)
  local rec, text = record(c), nil
  local key = c.key .. "/" .. place
  local gear = place == "worn" and (type(c.rec.gear) == "table" and c.rec.gear or EMPTY) or nil
  if gear then
    if cache[key] and cache[key].gear == gear then return cache[key], true end -- a new read is a new table
    local out = {}
    for _, slot in ipairs(Ch.GEAR) do
      local id, suffix = parts(gear[slot])
      if id then out[#out + 1] = id .. ":" .. suffix .. ":1:b" end
    end
    text = table.concat(out, ";")
  else
    text = rec and rec[place]
    if place == "sale" and text and now() - (tonumber(rec.saleAt) or 0) > Bl.SALE_KEEP then text = nil end
  end
  if type(text) ~= "string" then return EMPTY, false end
  local had = cache[key]
  if had and had.text == text then had.gear = gear; return had, true end
  local out = { text = text, gear = gear, byID = {} }
  for id, suffix, n, b in text:gmatch("(%d+):(%-?%d+):(%d+)([^;]*)") do
    id, n = tonumber(id), tonumber(n)
    out[#out + 1] = { id = id, suffix = tonumber(suffix), n = n, bound = b == ":b" or nil }
    out.byID[id] = (out.byID[id] or 0) + n
  end
  cache[key] = out
  return out, true
end

function Bl.link(id, suffix)
  return (suffix or 0) == 0 and ("item:" .. id) or ("item:" .. id .. "::::::" .. suffix .. ":")
end

-- name, icon, quality: as the character saw it, else the client's or the gear catalog's.
function Bl.look(id, suffix)
  local saved = names()[id .. ":" .. (suffix or 0)]
  local icon = type(C_Item) == "table" and try(C_Item.GetItemIconByID, id) or nil
  if type(saved) == "string" then
    return saved:sub(2), icon or select(10, ns.itemInfo(id)) or ns.QUESTION_ICON, tonumber(saved:sub(1, 1)) or 1
  end
  local name, known, quality = Ch.itemLook(Bl.link(id, suffix))
  return name, icon or known, quality
end

-- Who on this realm and faction has an item (any bonus): { { c, total, bags, bank, ... } } the most
-- first, and the sum.
function Bl.holders(id)
  local out, sum = {}, 0
  local me = Ch.store()[Ch.me()]
  local side = type(me) == "table" and me.faction or nil
  for _, c in ipairs(Ch.list({ realm = Ch.realm(), faction = side })) do
    local h = { c = c, total = 0 }
    for _, place in ipairs(Bl.PLACES) do
      local n = Bl.items(c, place).byID[id] or 0
      if n > 0 then h[place] = n; h.total = h.total + n end
    end
    if h.total > 0 then out[#out + 1] = h; sum = sum + h.total end
  end
  table.sort(out, function(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return a.c.name < b.c.name
  end)
  return out, sum
end

local function placesText(h, words, sep)
  local bits = {}
  for _, place in ipairs(Bl.PLACES) do
    if h[place] then bits[#bits + 1] = words == PLACE_SHORT and (words[place] .. " " .. h[place]) or (h[place] .. " " .. words[place]) end
  end
  return table.concat(bits, sep or ", ")
end

-- The tooltip's lines: { { left, right } }. Nothing when all there is sits in your own bags or on you.
-- Kept until something is filed: the game draws a tooltip again many times a second in places.
local tips, tipsFor = {}, nil
local tipLines
function Bl.tipLines(id, full)
  local stamp = (Bl.version or 0) .. "|" .. (Ch.version or 0) .. "|" .. math.floor(now() / 60)
  if stamp ~= tipsFor then tips, tipsFor = {}, stamp end
  local key = full and -id or id
  if not tips[key] then tips[key] = tipLines(id, full) end
  return tips[key]
end
function tipLines(id, full)
  local list, sum = Bl.holders(id)
  local me = list[1]
  if #list == 0 or (#list == 1 and me.c.me and not (me.bank or me.mail or me.sale)) then return {} end
  if #list == 1 and me.c.me then return { { "You have " .. sum, placesText(me, PLACE_SHORT) } } end
  if full then
    local out = { { "Your characters have", tostring(sum) } }
    for _, h in ipairs(list) do out[#out + 1] = { "  " .. Ch.shown(h.c.name), placesText(h, PLACE_SHORT) } end
    return out
  end
  local bits = {}
  for i = 1, math.min(Bl.TIP_NAMES, #list) do bits[i] = Ch.shown(list[i].c.name) .. " " .. list[i].total end
  if #list > Bl.TIP_NAMES then bits[#bits + 1] = "+" .. (#list - Bl.TIP_NAMES) .. " more" end
  return { { "Yours: " .. sum, table.concat(bits, ", ") } }
end

-- Items whose name has every word you typed (or that ID), on every character of the account:
-- { { id, suffix, name, icon, quality, total, holders = { { c, bags, bank, ..., total, bound } } } },
-- names starting with the text first.
function Bl.search(text)
  text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local words, id = {}, tonumber(text)
  for w in text:gmatch("%S+") do words[#words + 1] = w end
  if #text < 2 then return {} end
  local found, out, hit = {}, {}, {}
  local function matches(key, e)
    if hit[key] ~= nil then return hit[key] end
    local ok = e.id == id
    if not ok then
      local name = Bl.look(e.id, e.suffix):lower()
      ok = true
      for _, w in ipairs(words) do if not name:find(w, 1, true) then ok = false; break end end
    end
    hit[key] = ok
    return ok
  end
  for _, c in ipairs(Ch.list()) do
    for _, place in ipairs(Bl.PLACES) do
      for _, e in ipairs(Bl.items(c, place)) do
        local key = e.id .. ":" .. e.suffix
        if matches(key, e) then
          local r = found[key]
          if not r then
            r = { id = e.id, suffix = e.suffix, total = 0, holders = {} }
            r.name, r.icon, r.quality = Bl.look(e.id, e.suffix)
            r.first = r.name:lower():sub(1, #text) == text
            found[key], out[#out + 1] = r, r
          end
          local h = r.holders[#r.holders]
          if not h or h.c ~= c then h = { c = c, total = 0, bound = true }; r.holders[#r.holders + 1] = h end
          h[place] = (h[place] or 0) + e.n
          h.total, r.total = h.total + e.n, r.total + e.n
          if not e.bound then h.bound = nil end
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.first ~= b.first then return a.first end
    if a.name ~= b.name then return a.name < b.name end
    if a.id ~= b.id then return a.id < b.id end
    return a.suffix < b.suffix
  end)
  return out
end

function Bl.forget(c)
  local all = ns.db().holdings
  if type(all) == "table" and type(all[c.realm]) == "table" then all[c.realm][c.name] = nil end
  Bl.version = (Bl.version or 0) + 1
end

----------------------------------------------------------------------------
-- On the Characters page (Characters.lua draws these)
----------------------------------------------------------------------------

Bl.query = ""
local showing, typed = Bl.PAGE, 0
local function line(U, s, x, y, w, kind, color, justify)
  local h, fs = U.T(s, x, y, w, kind, color, justify)
  if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
  return h
end
local function setQuery(q)
  if q == Bl.query then return end
  Bl.query, showing = q, Bl.PAGE
  typed = typed + 1
  local run = typed
  ns.after(0.2, function() if run == typed and ns.refreshTab then ns.refreshTab("characters") end end) -- once you stop typing
end

-- The search box; true while it holds a search.
function Bl.searchBox(U, y)
  local W = U.W
  local on = Bl.query:match("%S%s*%S") ~= nil
  U.entry("HeldSearch", 6, y, W - (on and 92 or 12), Bl.query, setQuery, function() U.refresh() end, 60)
  if on then
    U.btn("Clear", W - 78, y - 1, 78, function() Bl.query, showing = "", Bl.PAGE; U.refresh() end, false).codexLabel = "Clear character search"
  end
  return y + 34, on
end

local function seen(c, h)
  local rec, oldest = record(c) or {}, nil
  for _, place in ipairs(Bl.PLACES) do
    if h[place] and place ~= "worn" then
      local at = tonumber(rec[place .. "At"])
      if at then oldest = math.min(oldest or at, at) end
    end
  end
  return oldest and Ch.ago({ at = oldest }, c.me and now() - oldest < 3600) or ""
end

function Bl.results(U, y)
  local C, W, K = ns.C, U.W, ns.art.book.kit
  local list = Bl.search(Bl.query)
  if #list == 0 then
    local h = U.T("None of your characters has that, as far as the Codex has seen. Bags are filed as you play, the bank and the mail each time you open them.",
      16, y + 14, W - 32, "small", C.light, "CENTER")
    U.box(0, y, W, h + 28, C.panel, C.edge)
    return y + h + 40
  end
  local here = Ch.realm()
  y = y + U.sectionTitle(#list == 1 and "1 item" or (#list .. " items"), y)
  for i = 1, math.min(#list, showing) do
    local r = list[i]
    local h = 34 + #r.holders * 18 + 6
    U.box(0, y, W, h, C.panel, C.edge)
    K.seal(U, r.icon, 12, y + 8, 22)
    line(U, Ch.shown(r.name), 44, y + 11, W - 120, "body", Ch.QUALITY[r.quality] or C.light)
    line(U, tostring(r.total), W - 74, y + 11, 60, "body", C.gold, "RIGHT")
    Ch.itemTip(U.hit(4, y + 2, W - 8, 30, r.name, nil, nil, "Held " .. ns.plain(r.name)), Bl.link(r.id, r.suffix))
    local yy = y + 34
    for _, q in ipairs(r.holders) do
      local c = q.c
      line(U, Ch.shown(c.name) .. (c.realm ~= here and (" (" .. ns.plain(c.realm) .. ")") or ""), 44, yy, 150, "small", Ch.classColor(c.rec))
      line(U, placesText(q, PLACE_TEXT) .. (q.bound and not q.worn and "  (soulbound)" or ""), 198, yy, W - 198 - 120, "small", C.light)
      line(U, seen(c, q), W - 118, yy, 104, "small", C.dim, "RIGHT")
      U.hit(40, yy - 2, W - 48, 18, Ch.shown(c.name), "Click to see everything on this character.", function() Ch.show(c.key) end, "Holder " .. c.name)
      yy = yy + 18
    end
    y = y + h + 8
  end
  if #list > showing then
    U.btn("Show more (" .. (#list - showing) .. ")", (W - 180) / 2, y, 180, function() showing = showing + Bl.PAGE; U.refresh() end).codexLabel = "Show more items"
    y = y + 32
  end
  return y
end

local CELL = 38
local function grid(U, title, c, place, note, y)
  local C, W, K = ns.C, U.W, ns.art.book.kit
  local items, known = Bl.items(c, place)
  if not known and not note then return y end
  if known and #items == 0 and place ~= "bags" and place ~= "bank" then return y end
  y = y + 6 + U.sectionTitle(title, y + 6)
  if not known or #items == 0 then return y + U.T(known and "Empty." or note, 0, y, W, "small", C.dim) + 8 end
  local per = math.floor((W - 16) / CELL)
  local rows = math.ceil(#items / per)
  local x0 = math.floor((W - math.min(per, #items) * CELL) / 2)
  U.box(0, y, W, rows * CELL + 14, C.panel, C.edge)
  for i, e in ipairs(items) do
    local x, yy = x0 + ((i - 1) % per) * CELL, y + 7 + math.floor((i - 1) / per) * CELL
    local name, icon = Bl.look(e.id, e.suffix)
    K.seal(U, icon, x + 5, yy + 5, CELL - 10)
    if e.n > 1 then
      U.rect(x + 12, yy + CELL - 17, CELL - 16, 12, { 0, 0, 0, 0.65 }, "border", 5)
      line(U, tostring(e.n), x + 2, yy + CELL - 17, CELL - 7, "small", C.light, "RIGHT")
    end
    local hb = U.hit(x, yy, CELL, CELL, Ch.shown(name), nil, nil, "Carried " .. ns.plain(name))
    Ch.itemTip(hb, Bl.link(e.id, e.suffix))
  end
  y = y + rows * CELL + 18
  local rec = record(c)
  return y + line(U, #items .. (#items == 1 and " kind of item, " or " kinds of items, ")
    .. Ch.ago({ at = rec and rec[place .. "At"] }, false), 0, y, W, "small", C.dim, "CENTER") + 6
end

-- A character's sheet: bags, bank, mail and auctions.
function Bl.sheet(U, c, y)
  local C, rec = ns.C, record(c)
  y = grid(U, "Bags", c, "bags", "Log in to this character once and its bags show here.", y)
  y = grid(U, "Bank", c, "bank", "Open the bank once on this character and the Codex remembers what's in it.", y)
  y = grid(U, "In the mailbox", c, "mail", nil, y)
  local left = rec and tonumber(rec.mailEnds) and (rec.mailEnds - now()) / 86400
  if left then
    local d = math.floor(left)
    y = y + U.T(left <= 0 and "Mail on this character may have run out since." or ("The first mail runs out in "
      .. (d < 1 and "less than a day" or d == 1 and "1 day" or (d .. " days")) .. "."), 0, y, U.W, "small", left < 3 and C.gold or C.dim, "CENTER") + 8
  end
  return grid(U, "On the auction house", c, "sale", nil, y)
end

-- /codex has <item>: the Characters page with that search.
function Bl.slash(rest)
  Bl.query, showing = (rest or ""):gsub("|c[^|]*|H.-|h%[(.-)%]|h|r", "%1"):gsub("^%s+", ""):gsub("%s+$", ""):sub(1, 60), Bl.PAGE
  Ch.show(nil)
  ns.openTab("characters")
end

----------------------------------------------------------------------------
-- Item tooltips and events
----------------------------------------------------------------------------

-- No field is ever written on the game's tooltip, and it is only shown again from the old script
-- hook: after a data post-call the game sizes it itself.
local tipSeen = setmetatable({}, { __mode = "k" })
local function itemTip(tip, ref, script)
  if ns.db().noHeldTooltip or type(tip) ~= "table" or type(tip.AddDoubleLine) ~= "function" then return end
  local id = tonumber(ref)
  if not id then
    local _, link = try(tip.GetItem, tip)
    id = parts(link)
  end
  if not id or id == 6948 then return end
  local stamp = id .. "@" .. tostring(GetTime and GetTime() or 0)
  if tipSeen[tip] == stamp then return end
  local lines = Bl.tipLines(id, type(IsShiftKeyDown) == "function" and IsShiftKeyDown() and true or false)
  if #lines == 0 then return end
  tipSeen[tip] = stamp
  for _, l in ipairs(lines) do tip:AddDoubleLine(l[1], l[2], 0.85, 0.7, 0.35, 0.9, 0.87, 0.78) end
  if script and tip.Show then pcall(tip.Show, tip) end
end
Bl.itemTip = itemTip

local function hookTips()
  if type(TooltipDataProcessor) == "table" and TooltipDataProcessor.AddTooltipPostCall and type(Enum) == "table" and Enum.TooltipDataType then
    Bl.tooltipHook = pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, function(tip, data)
      if tip ~= GameTooltip and tip ~= ItemRefTooltip then return end -- not the compare tooltips beside it
      pcall(ns.perfRun, "Belongings.lua tooltip", itemTip, tip, data and data.id)
    end) and "data" or nil
    if Bl.tooltipHook then return end
  end
  for _, tip in ipairs({ GameTooltip or false, ItemRefTooltip or false }) do
    if type(tip) == "table" and type(tip.HookScript) == "function" then
      pcall(tip.HookScript, tip, "OnTooltipSetItem", function(self) pcall(ns.perfRun, "Belongings.lua tooltip", itemTip, self, nil, true) end)
      pcall(tip.HookScript, tip, "OnTooltipCleared", function(self) tipSeen[self] = nil end)
      Bl.tooltipHook = "script"
    end
  end
end

local started
function ns.startBelongings()
  if started then return end
  started = true
  local f = CreateFrame("Frame")
  for _, ev in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "MAIL_SHOW",
    "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "OWNED_AUCTIONS_UPDATED", "PLAYER_LOGOUT" }) do
    pcall(f.RegisterEvent, f, ev)
  end
  if ns.perfWatch then ns.perfWatch(f, "Belongings.lua") end
  f:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_LOGOUT" then
      if dirty then Bl.read(true) end
    elseif ev == "BANKFRAME_CLOSED" then
      -- something moved in the last moment: it is read now, before the bank is out of sight
      if bankOpen and dirty then bankClosing = true; pcall(Bl.read); bankClosing = nil; soon(Bl.DELAY) end
      bankOpen = false
    elseif ev == "MAIL_SHOW" then mailSeen = true
    elseif ev == "MAIL_CLOSED" then if mailNew then Bl.read() end
    elseif ev == "MAIL_SEND_SUCCESS" then mailSent()
    elseif ev == "MAIL_FAILED" then sending = nil
    elseif ev == "MAIL_INBOX_UPDATE" and not mailSeen then -- no mailbox opened yet: an empty inbox says nothing
    else
      if ev == "BANKFRAME_OPENED" then bankOpen = true end
      if ev == "MAIL_INBOX_UPDATE" then mailNew = true end
      soon((bankOpen or mailNew) and Bl.QUICK or Bl.DELAY)
    end
  end)
  if type(hooksecurefunc) == "function" and type(SendMail) == "function" then
    pcall(hooksecurefunc, "SendMail", function(to) pcall(mailSending, to) end)
  end
  hookTips()
  soon(Bl.DELAY)
  ns.after(25, function() pcall(Bl.tidy) end)
end

function ns.belongingsDebugLines()
  local rec = mine()
  local function n(place) local l, known = Bl.items({ rec = {}, realm = Ch.realm(), name = Ch.me(), key = "debug" }, place); return known and #l or "not read" end
  return { "belongings: bags " .. n("bags") .. ", bank " .. n("bank") .. ", mail " .. n("mail") .. ", auctions " .. n("sale")
    .. ", tooltip hook " .. tostring(Bl.tooltipHook) .. (rec.bagsAt and "" or ", nothing filed yet") }
end
