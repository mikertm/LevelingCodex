-- Characters.lua (ns.characters, Ch): every character you play on this account, on one page (the
-- Characters tab in the Stats group): level, XP and rested XP, gold, zone, professions and worn gear.
-- db.characters[realm][name] is written by each character for itself a few seconds after something
-- changes, and read by the others; the auction house's Upgrades page rates gear for your alts with it
-- (Ch.context). Read-only: nothing here touches a bag, the bank or another frame. Without saved
-- variables only the character you're on shows.
local _, ns = ...
local try = ns.quests.try

local Ch = {}
ns.characters = Ch

Ch.SAVE_DELAY = 3          -- seconds from the first change of a burst to the one read that files it
Ch.REST_HOUR = 0.05 / 8    -- rested XP gained per hour asleep: 5% of a level every 8 hours
Ch.REST_OUT = 0.25         -- the share of that away from an inn or city
Ch.REST_CAP = 1.5          -- rested XP stops at a level and a half
Ch.MAX_LEVEL = 60

local GEAR = { 1, 2, 3, 15, 5, 9, 10, 6, 7, 8, 11, 12, 13, 14, 16, 17, 18 }
local SLOT_NAMES = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [15] = "Back", [5] = "Chest", [9] = "Wrist",
  [10] = "Hands", [6] = "Waist", [7] = "Legs", [8] = "Feet", [11] = "Ring", [12] = "Ring", [13] = "Trinket",
  [14] = "Trinket", [16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
Ch.GEAR, Ch.SLOT_NAMES = GEAR, SLOT_NAMES

local function now() return tonumber(try(time)) or 0 end
local function num(v) -- a number add-ons may read (Forever hides some), else nil
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return tonumber(v)
end

----------------------------------------------------------------------------
-- The records
----------------------------------------------------------------------------

function Ch.realm()
  local r = try(GetRealmName)
  return type(r) == "string" and r ~= "" and r or "?"
end
function Ch.me()
  local n = try(UnitName, "player")
  return type(n) == "string" and n ~= "" and n or "?"
end
function Ch.store(realm)
  local db = ns.db()
  if type(db.characters) ~= "table" then db.characters = {} end
  realm = realm or Ch.realm()
  if type(db.characters[realm]) ~= "table" then db.characters[realm] = {} end
  return db.characters[realm]
end
local function mine()
  local s, name = Ch.store(), Ch.me()
  if type(s[name]) ~= "table" then s[name] = {} end
  return s[name]
end

-- What changes all the time: level, XP, rest, gold, place.
local function readNow(rec)
  local _, class = UnitClass("player")
  rec.class = class
  local _, race = try(UnitRace, "player")
  rec.race = race or rec.race
  rec.faction = try(UnitFactionGroup, "player") or rec.faction
  rec.level = num(UnitLevel("player")) or rec.level or 1
  local most = num(try(UnitXPMax, "player"))
  if most and most > 0 then
    rec.xp, rec.xpMax = num(try(UnitXP, "player")) or 0, most
    rec.rested = num(try(GetXPExhaustion)) or 0
  end
  rec.resting = try(IsResting) and true or nil
  rec.gold = num(try(GetMoney)) or rec.gold
  local zone = try(GetRealZoneText) or try(GetZoneText)
  if type(zone) == "string" and zone ~= "" then rec.zone = zone end
  rec.at = now()
end

local function shortKey(link)
  local L = ns.loot
  if L and L.itemKey then return L.itemKey(link) end
  return type(link) == "string" and link:match("(item:[%d:%-]+)") or nil
end

-- What changes now and then: worn gear, professions, what you can wear, the build gear is rated for.
local function readKit(rec)
  if type(GetInventoryItemLink) == "function" then
    local gear, n = {}, 0
    for _, slot in ipairs(GEAR) do
      local key = shortKey(try(GetInventoryItemLink, "player", slot))
      if key then gear[slot] = key; n = n + 1 end
    end
    -- nothing at all on a character who wore something: the client isn't ready, not a naked hero
    if n > 0 or type(rec.gear) ~= "table" or not next(rec.gear) then rec.gear = gear end
  end
  if ns.profSkillSnapshot and ns.PROF_ORDER then
    local old = type(rec.profs) == "table" and rec.profs or {}
    local profs, snap = {}, ns.profSkillSnapshot()
    for _, key in ipairs(ns.PROF_ORDER) do
      local r = snap[key]
      if r and r.rank then profs[key] = { r.rank, r.cap, (r.bonus or 0) > 0 and r.bonus or nil }
      elseif r and (r.hidden or r.unavailable) then profs[key] = old[key] end
    end
    rec.profs = profs
  end
  local L = ns.loot
  if L and L.profile and L.proficiencies then
    local p = L.profile({ class = rec.class, level = rec.level })
    if p then
      rec.spec, rec.profileKey = p.label, p.key
      rec.profile = p.custom and p or nil -- your own stat weights travel whole
    end
    local can = L.proficiencies()
    if can and (can.weaponKnown or can.armorKnown or type(rec.can) ~= "table") then rec.can = can end
  end
end

local pending, pendingKit
function Ch.save(kit)
  local rec = mine()
  readNow(rec)
  if kit or type(rec.gear) ~= "table" then readKit(rec) end
  Ch.version = (Ch.version or 0) + 1
  return rec
end
-- One read for a burst of changes.
function Ch.saveSoon(kit)
  pendingKit = pendingKit or kit
  if pending then return end
  pending = true
  ns.after(Ch.SAVE_DELAY, function()
    local k = pendingKit
    pending, pendingKit = nil, nil
    if Ch.leaving then return end
    Ch.save(k)
    if ns.refreshTab then ns.refreshTab("characters") end
  end)
end

-- Rested XP now: what was filed, plus what the time away adds (an estimate for the others).
-- Returns the XP and whether it is estimated.
function Ch.rested(rec, isMe)
  local most = tonumber(rec.xpMax) or 0
  if most <= 0 or (rec.level or 1) >= Ch.MAX_LEVEL then return nil end
  local have = tonumber(rec.rested) or 0
  if isMe then return have, false end
  local hours = math.max(0, now() - (tonumber(rec.at) or now())) / 3600
  local gain = hours * Ch.REST_HOUR * most * (rec.resting and 1 or Ch.REST_OUT)
  local all = math.min(math.max(have, most * Ch.REST_CAP), have + gain)
  return math.floor(all), gain >= 1
end

-- Every character: you first, then your side of your realm, its other side, the other realms; by level. opts.realm / opts.faction narrow it.
function Ch.list(opts)
  opts = opts or {}
  local out, here, me = {}, Ch.realm(), Ch.me()
  local side = try(UnitFactionGroup, "player")
  local all = type(ns.db().characters) == "table" and ns.db().characters or {}
  for realm, chars in pairs(all) do
    if type(chars) == "table" and (not opts.realm or opts.realm == realm) then
      for name, rec in pairs(chars) do
        if type(rec) == "table" and rec.class and (not opts.faction or rec.faction == opts.faction) then
          out[#out + 1] = { name = name, realm = realm, rec = rec, key = realm .. "/" .. name,
            me = realm == here and name == me or nil }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if (a.me or false) ~= (b.me or false) then return a.me == true end
    if (a.realm == here) ~= (b.realm == here) then return a.realm == here end
    if a.realm ~= b.realm then return a.realm < b.realm end
    local fa, fb = a.rec.faction or "", b.rec.faction or ""
    if fa ~= fb then
      if (fa == side) ~= (fb == side) then return fa == side end
      return fa < fb
    end
    local la, lb = a.rec.level or 0, b.rec.level or 0
    if la ~= lb then return la > lb end
    return a.name < b.name
  end)
  return out
end
function Ch.get(key)
  for _, c in ipairs(Ch.list()) do if c.key == key then return c end end
end

function Ch.forget(key)
  local c = Ch.get(key)
  if not c or c.me then return false end
  ns.db().characters[c.realm][c.name] = nil
  for _, kept in ipairs({ "netWorth", "shopStock" }) do -- the auction pages count your other characters too
    local all = ns.db()[kept]
    if type(all) == "table" and type(all[c.realm]) == "table" then all[c.realm][c.name] = nil end
  end
  if type(ns.db().shopMail) == "table" then ns.db().shopMail[c.key] = nil end
  if ns.belongings then ns.belongings.forget(c) end
  Ch.version = (Ch.version or 0) + 1
  return true
end

-- An alt's profession skills as the gear rating asks for them: [skill line] = rank with its bonus.
local function skillsOf(rec)
  if type(rec.profs) ~= "table" then return nil end
  local out = {}
  for key, r in pairs(rec.profs) do
    local P = ns.P and ns.P[key]
    if P and type(r) == "table" then out[P.skillLine] = (tonumber(r[1]) or 0) + (tonumber(r[3]) or 0) end
  end
  out[2938], out[2941] = out[164], out[202] -- Forever's second lines for the same craft
  return out
end

-- A gear-rating context (LootCompare.lua) for one of your characters: the live one for you, the
-- filed gear, build and proficiencies for an alt. nil, why when it can't be rated.
function Ch.context(c)
  local L = ns.loot
  if not (L and L.context and L.compare) then return nil, "the loot module isn't loaded" end
  if c.me then return L.context() end
  local rec = c.rec
  if type(rec.gear) ~= "table" then return nil, "log in to it once so the Codex can read its gear" end
  local slots = {}
  for _, slot in ipairs(L.slotOrder) do
    local key = rec.gear[slot]
    slots[slot] = key and L.item(key) or false
  end
  local ctx = L.context({ class = rec.class, race = rec.race, faction = rec.faction, level = rec.level or 1,
    profileKey = rec.profileKey or "guide", snapshot = { slots = slots, equipmentKnown = true, bagLinks = {} } })
  ctx.preview = true
  ctx.professions = skillsOf(rec)
  if type(rec.can) == "table" then ctx.proficiencies = rec.can end
  if type(rec.profile) == "table" then ctx.profile = rec.profile end
  return ctx
end

----------------------------------------------------------------------------
-- The page
----------------------------------------------------------------------------

local open      -- the key of the character whose page shows
local forgetKey, forgetAt
local asked = {}

local QUALITY = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0.25, 0.6, 1 }, { 0.75, 0.42, 1 }, { 1, 0.5, 0 } }

local function className(rec)
  local names = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE
  local n = names and names[rec.class]
  return type(n) == "string" and ns.plain(n) ~= "" and ns.plain(n) or (rec.class:sub(1, 1) .. rec.class:sub(2):lower())
end
local function classColor(rec)
  local c = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[rec.class]
  return c and c.r and { c.r, c.g, c.b, 1 } or ns.C.light
end
-- A name as the game gives it: plain() would drop an accented name's letters.
local function shown(name)
  return name:find("[\128-\255]") and name or ns.plain(name)
end
local function ago(rec, isMe)
  if isMe then return "playing now" end
  local s = math.max(0, now() - (tonumber(rec.at) or 0))
  if s < 3600 then return "seen " .. math.max(1, math.floor(s / 60)) .. " min ago" end
  if s < 86400 then return "seen " .. math.floor(s / 3600) .. " h ago" end
  local d = math.floor(s / 86400)
  return "seen " .. d .. (d == 1 and " day ago" or " days ago")
end
local function pct(part, whole) return math.floor(part * 100 / math.max(1, whole)) end
local function oneLine(U, s, x, y, w, kind, color, justify)
  local h, fs = U.T(s, x, y, w, kind, color, justify)
  if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
  return h
end

-- The XP bar: XP in purple, rested XP past it in blue.
local XP, REST = { 0.58, 0.31, 0.75, 1 }, { 0.25, 0.45, 0.9, 1 }
local function xpBar(U, rec, x, y, w, isMe)
  local K = ns.art.book.kit
  local most = tonumber(rec.xpMax) or 0
  if most <= 0 then K.bar(U, x, y, w, 0, 1, XP, 7); return end
  local fill = w * math.min(1, (rec.xp or 0) / most)
  local rested = Ch.rested(rec, isMe) or 0
  local more = math.min(w - fill, w * rested / most)
  -- the rested stretch lies under the XP, so both keep the bar's round ends (a full bar would turn green)
  K.bar(U, x, y, w, more >= 1 and math.min(fill + more, w - 0.01) or 0, w, REST, 7)
  if fill >= 1 then
    if ns.art.kit() then U.slice(x, y, math.max(7, fill), 7, "fill", XP, nil, 3) else U.rect(x, y, fill, 7, XP, nil, 3) end
  end
end
local function restText(rec, isMe)
  local rested, guess = Ch.rested(rec, isMe)
  if not rested then return nil end
  if rested < 1 then return "not rested" end
  local p = pct(rested, rec.xpMax)
  return (guess and "about " or "") .. p .. "% rested" .. (p >= 150 and " (full)" or "")
end

local function profRows(rec)
  local out = {}
  for _, key in ipairs(ns.PROF_ORDER or {}) do
    local r, P = type(rec.profs) == "table" and rec.profs[key], ns.P and ns.P[key]
    if type(r) == "table" and P then out[#out + 1] = { name = P.name, icon = P.icon, rank = r[1], cap = r[2] } end
  end
  return out
end

-- An item's name, icon and colour: the client's, else the gear catalog's; asked for once if neither.
local function itemLook(key)
  local id = tonumber(key:match("item:(%d+)"))
  local name, _, quality, ilvl, _, _, _, _, _, icon = ns.itemInfo(key)
  if not name and id then
    local items = ns.lootData and ns.lootData.items
    local it = items and items[id]
    if it then name, quality, ilvl, icon = it.name, it.quality, it.level, it.icon end
    if not asked[id] then
      asked[id] = true
      if type(C_Item) == "table" then try(C_Item.RequestLoadItemDataByID, id) end
      ns.after(1, function() if ns.refreshTab then ns.refreshTab("characters") end end)
    end
  end
  icon = icon or (type(C_Item) == "table" and try(C_Item.GetItemIconByID, id)) or ns.QUESTION_ICON
  return name and ns.plain(name) or "Loading...", icon, quality or 1, ilvl
end
local function itemTip(hb, key)
  hb:SetScript("OnEnter", function(self)
    local tip = GameTooltip
    if tip and type(tip.SetHyperlink) == "function" then
      tip:SetOwner(self, "ANCHOR_RIGHT")
      if pcall(tip.SetHyperlink, tip, key) then tip:Show(); return end
    end
    ns.art.showTip(self)
  end)
  hb:SetScript("OnLeave", function(self)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
  end)
end

-- Belongings.lua draws on this page with these.
Ch.QUALITY, Ch.classColor, Ch.shown, Ch.ago, Ch.itemLook, Ch.itemTip = QUALITY, classColor, shown, ago, itemLook, itemTip
-- Opens a character's sheet (nil = the list).
function Ch.show(key)
  open = key
  if ns.ui and ns.ui.shownTab and ns.ui.shownTab() == "characters" then
    ns.ui.refresh()
    ns.ui.scrollTo(0)
  end
end

local function worth(c)
  local all = ns.db().netWorth
  local rec = type(all) == "table" and type(all[c.realm]) == "table" and all[c.realm][c.name]
  return type(rec) == "table" and ns.auctionWorth and ns.auctionWorth.total(rec) or nil
end

local ROW = 74
local function row(U, c, y, sheet)
  local C, W, K, rec = ns.C, U.W, ns.art.book.kit, c.rec
  U.box(0, y, W, ROW, C.panel, c.me and C.gold or C.edge)
  K.round(U, "classicon_" .. rec.class:lower(), 34, y + ROW / 2, 38, "ring")
  local x, rx = 66, W - 170
  oneLine(U, shown(c.name), x, y + 9, rx - x - 8, "head", classColor(rec))
  local what = "Level " .. (rec.level or "?") .. " " .. (rec.spec and rec.spec ~= "Leveling" and (ns.plain(rec.spec) .. " ") or "") .. className(rec)
  oneLine(U, what .. (rec.zone and ("  -  " .. ns.plain(rec.zone)) or ""), x, y + 32, rx - x - 8, "small", C.light)
  if (rec.level or 1) < Ch.MAX_LEVEL and (rec.xpMax or 0) > 0 then
    xpBar(U, rec, x, y + 46, rx - x - 12, c.me)
    oneLine(U, pct(rec.xp or 0, rec.xpMax) .. "% of the level, " .. (restText(rec, c.me) or ""), x, y + 55, rx - x - 8, "small", C.dim)
  else
    oneLine(U, (rec.level or 1) >= Ch.MAX_LEVEL and "Level 60: the road is done." or "", x, y + 50, rx - x - 8, "small", C.dim)
  end
  oneLine(U, rec.gold and ns.coins(rec.gold) or "", rx, y + 11, 156, "body", C.light, "RIGHT")
  oneLine(U, ago(rec, c.me), rx, y + 32, 156, "small", c.me and C.green or C.dim, "RIGHT")
  local px = W - 14
  local profs = profRows(rec)
  for i = #profs, 1, -1 do
    if px - 20 < rx then break end
    px = px - 20
    K.glyph(U, profs[i].icon, px, y + 50, 16)
  end
  local hb = U.hit(0, y, W, ROW, shown(c.name), not sheet and "Click to see worn gear, bags, bank and more." or nil, not sheet and function()
    open = c.key
    U.refresh()
    U.scrollTo(0)
  end or nil, "Character " .. c.name)
  local tips = {}
  for _, p in ipairs(profs) do tips[#tips + 1] = { p.name, p.rank .. " / " .. (p.cap or "?") } end
  hb.tipRows = #tips > 0 and tips or nil
  return y + ROW + 8
end

local function overview(U)
  local C, W, K = ns.C, U.W, ns.art.book.kit
  local list = Ch.list()
  local gold, levels = 0, 0
  for _, c in ipairs(list) do gold, levels = gold + (c.rec.gold or 0), levels + (c.rec.level or 0) end
  local y = K.header(U, W, "CHARACTERS  -  EVERYONE YOU PLAY", "Your characters", nil, nil,
    #list .. (#list == 1 and " HERO" or " HEROES"), C.gold)
  oneLine(U, "Together: " .. ns.coins(gold) .. " in the purse, " .. levels .. " levels.", 0, y, W, "body", C.light, "CENTER")
  y = y + 24
  local Bl = ns.belongings
  if Bl then
    local searching
    y, searching = Bl.searchBox(U, y)
    if searching then return Bl.results(U, y) end
  end
  local heading
  for _, c in ipairs(list) do
    local h = ns.plain(c.realm) .. (c.rec.faction and ("  -  " .. ns.plain(c.rec.faction)) or "")
    if h ~= heading then heading = h; y = y + U.sectionTitle(h, y) end
    y = row(U, c, y)
  end
  if #list <= 1 then
    y = y + U.T(ns.settingsLost and "Forever didn't load your saved settings this time, so only this character shows."
      or "Your other characters join this page once you've logged in to each of them with the Codex on.",
      0, y + 4, W, "small", C.dim, "CENTER") + 12
  end
  return y
end

local function detail(U, c)
  local C, W, K, rec = ns.C, U.W, ns.art.book.kit, c.rec
  local y = K.header(U, W, ns.plain(c.realm):upper() .. (rec.faction and ("  -  " .. ns.plain(rec.faction):upper()) or ""),
    "Character sheet", "All characters", function() open = nil; U.refresh() end)
  y = row(U, c, y, true)

  -- worn gear, two to a row
  y = y + U.sectionTitle("Worn gear", y)
  local gear = type(rec.gear) == "table" and rec.gear or {}
  local top, cw = y, math.floor((W - 24) / 2)
  local per = math.ceil(#GEAR / 2)
  U.box(0, top, W, per * 30 + 16, C.panel, C.edge)
  local sum, n = 0, 0
  for i, slot in ipairs(GEAR) do
    local col = i > per and 1 or 0
    local gx, gy = 8 + col * (cw + 8), top + 8 + ((i - 1) % per) * 30
    local key = gear[slot]
    if key then
      local name, icon, quality, ilvl = itemLook(key)
      K.seal(U, icon, gx + 4, gy + 3, 22)
      oneLine(U, name, gx + 34, gy + 2, cw - 70, "small", QUALITY[quality] or C.light)
      oneLine(U, SLOT_NAMES[slot], gx + 34, gy + 15, cw - 70, "small", C.dim)
      if ilvl then
        oneLine(U, tostring(ilvl), gx + cw - 36, gy + 8, 30, "small", C.gold, "RIGHT")
        sum, n = sum + ilvl, n + 1
      end
      itemTip(U.hit(gx, gy, cw, 28, name, SLOT_NAMES[slot], nil, "Gear " .. SLOT_NAMES[slot]), key)
    else
      U.rect(gx + 4, gy + 3, 22, 22, { 0, 0, 0, 0.35 }, "border")
      oneLine(U, SLOT_NAMES[slot], gx + 34, gy + 8, cw - 70, "small", C.dim)
    end
  end
  y = top + per * 30 + 20
  if n > 0 then
    oneLine(U, "Average item level of what's worn: " .. math.floor(sum / n + 0.5), 0, y, W, "small", C.dim, "CENTER")
    y = y + 18
  end

  -- professions, two to a row
  local profs = profRows(rec)
  y = y + 6 + U.sectionTitle("Professions", y + 6)
  if #profs == 0 then
    y = y + U.T("None learned yet.", 0, y, W, "small", C.dim) + 8
  else
    top = y
    local rows = math.ceil(#profs / 2)
    U.box(0, top, W, rows * 34 + 14, C.panel, C.edge)
    for i, p in ipairs(profs) do
      local px, py = 8 + ((i - 1) % 2) * (cw + 8), top + 8 + math.floor((i - 1) / 2) * 34
      K.seal(U, p.icon, px + 4, py + 3, 22)
      oneLine(U, p.name, px + 34, py + 2, cw - 110, "small", C.light)
      oneLine(U, p.rank .. " / " .. (p.cap or "?"), px + cw - 76, py + 2, 70, "small", C.gold, "RIGHT")
      K.bar(U, px + 34, py + 18, cw - 40, p.rank, 300, C.accent, 7)
    end
    y = top + rows * 34 + 22
  end

  if ns.belongings then y = ns.belongings.sheet(U, c, y) end

  -- what the character is worth, and the two things you can do
  local w = worth(c)
  if w then
    y = y + U.T("Worth about " .. ns.coins(w) .. " in all: gold, bags, bank, auctions and mail at auction house prices.", 0, y, W, "small", C.light) + 8
  end
  if ns.auctionUpgrades and c.realm == Ch.realm() then
    y = y + U.T("At the auction house, the Upgrades tab finds better gear for " .. (c.me and "you" or "this character") .. ".", 0, y, W, "small", C.dim) + 8
  end
  if not c.me then
    local armed = forgetKey == c.key and now() - (forgetAt or 0) < 5
    U.btn(armed and "Click again to forget" or "Forget this character", 0, y, 200, function()
      if armed then Ch.forget(c.key); open, forgetKey = nil, nil
      else forgetKey, forgetAt = c.key, now() end
      U.refresh()
    end, false, "Takes it off this page with its bags, bank and net worth (for a character you deleted). It comes back if you log in to it.").codexLabel = "Forget character"
    y = y + 30
  end
  return y
end

local function render()
  local U = ns.ui
  local rec = mine()
  if not rec.class then Ch.save(true) end
  local c = open and Ch.get(open)
  if c then return detail(U, c), nil, nil, nil end
  open = nil
  return overview(U), nil, nil, nil
end
ns.addTab("characters", "Characters", render)

----------------------------------------------------------------------------
-- Events
----------------------------------------------------------------------------

local KIT = { PLAYER_EQUIPMENT_CHANGED = true, SKILL_LINES_CHANGED = true, TRAIT_CONFIG_UPDATED = true, PLAYER_LEVEL_UP = true,
  CHARACTER_POINTS_CHANGED = true }
function ns.startCharacters()
  local f = CreateFrame("Frame")
  for _, ev in ipairs({ "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD", "PLAYER_LEVEL_UP", "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION",
    "PLAYER_UPDATE_RESTING", "PLAYER_MONEY", "ZONE_CHANGED_NEW_AREA", "PLAYER_EQUIPMENT_CHANGED", "SKILL_LINES_CHANGED",
    "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED" }) do
    pcall(f.RegisterEvent, f, ev)
  end
  if ns.perfWatch then ns.perfWatch(f, "Characters.lua") end
  f:SetScript("OnEvent", function(_, ev)
    if ev == "PLAYER_LOGOUT" then
      -- the game answers 0 XP and no rest while it closes: only the time is right
      Ch.leaving = true
      local rec = Ch.store()[Ch.me()]
      if type(rec) == "table" and rec.class then rec.at = now() end
      return
    end
    Ch.saveSoon(KIT[ev] or ev == "PLAYER_ENTERING_WORLD")
  end)
  Ch.saveSoon(true)
end
