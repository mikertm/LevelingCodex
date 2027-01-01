-- One-click equip: a card offers the best gear upgrade sitting in your bags (looted, bought or a
-- quest reward), scored by the Loot Codex's own comparison, with an Equip button.
-- Equipping happens from a click (the card, its key binding or /codex equip), or, with
-- Settings > Helpers > Equip upgrades by themselves (db.equipAuto, off by default), when a new
-- upgrade lands in your bags; one try per item, never one that binds when equipped. The game's own "binds when equipped" popup is the player's to answer; the Codex never
-- accepts or hides it. Nothing here moves an item out of combat rules: the card waits for the fight.
local _, ns = ...
local L = ns.loot
local A = ns.art
local E = { skipped = {}, told = {}, list = {}, shown = 0, autoTried = {} }
L.equip = E
E.WAIT = 3          -- seconds before an equip the game didn't make is called a failure
E.BIND_WAIT = 30    -- while the game's bind popup waits for the player
E.SKIP_KEEP = 200   -- "Not now" choices kept per character
local WIDTH = 330

local function db() return ns.db() end
local function say(msg) ns.sayAs("loot", msg) end
local function call(fn, ...) if type(fn) == "function" then local ok, a, b = pcall(fn, ...); if ok then return a, b end end end
local function inCombat() return call(InCombatLockdown) or false end
local function skips()
  local c = ns.charDB()
  c.equipSkip = type(c.equipSkip) == "table" and c.equipSkip or {}
  return c.equipSkip
end

-- Where a bag item sits: bag, slot and its full link (equip by the exact link).
local function findInBags(key)
  local size = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
  local get = C_Container and C_Container.GetContainerItemInfo or GetContainerItemInfo
  if type(size) ~= "function" or type(get) ~= "function" then return end
  for bag = 0, 4 do
    local n = call(size, bag)
    for slot = 1, tonumber(n) or 0 do
      local ok, info, _, _, _, _, _, link = pcall(get, bag, slot)
      if ok and info then
        local bound
        if type(info) == "table" then link = info.hyperlink; bound = info.isBound end
        if link and L.itemKey(link) == key then return bag, slot, link, bound end
      end
    end
  end
end

-- Binds when equipped and not yet bound: the game asks first, and the item could sell instead.
local function bindNote(c)
  local bindType = select(14, ns.itemInfo(c.link or c.key))
  if bindType ~= 2 or c.bound then return end
  local p = ns.auction and ns.auction.price and call(ns.auction.price, c.item.id)
  local worth = p and (p.usual or p.low)
  if worth and worth > 0 then
    return "Binds when equipped (sells for about " .. ns.money(worth) .. "): the game asks you to confirm."
  end
  return "Binds when equipped: the game asks you to confirm."
end

local function statLine(r)
  local names = L.STAT_NAMES or {}
  local keys = {}
  for k, n in pairs(r.statDelta or {}) do if n ~= 0 and names[k] then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b)
    local da, db2 = math.abs(r.statDelta[a]), math.abs(r.statDelta[b])
    if da == db2 then return a < b end
    return da > db2
  end)
  local parts = {}
  for i = 1, math.min(4, #keys) do
    local d = r.statDelta[keys[i]]
    local n = math.floor(math.abs(d) + 0.5)
    parts[#parts + 1] = (d > 0 and "|cff7fdc7f+" or "|cffff8a80-") .. n .. " " .. names[keys[i]] .. "|r"
  end
  return table.concat(parts, ", ")
end

-- A weapon whose only doubt is the weapon skill (Forever's skill list may not say): offer it;
-- the game refuses an untrained weapon and the card says it didn't equip.
local function onlySkillCheck(r)
  if r.eligibility ~= "unknown" or type(r.eligibleWhy) ~= "table" or #r.eligibleWhy == 0 then return false end
  for _, why in ipairs(r.eligibleWhy) do
    if not why:find("^Check you have trained") and not why:find("^Weapon proficiency not known") then return false end
  end
  return true
end

-- What a comparison depends on besides the item: your level, class, profile, proficiencies, the
-- item data version and what you wear. While it is the same, an item compared before keeps its
-- result: every bag change (each loot, each grey sold at a vendor) compared every gear item in
-- your bags again (2-7 ms and ~450 KB of garbage with full bags, 2026-12-10).
E.compared, E.compareRuns = {}, 0
local sigParts = {}
function E.signature(ctx, s, noData)
  local p, pr = ctx.profile, ctx.proficiencies
  local n = 0
  local function put(v) n = n + 1; sigParts[n] = tostring(v) end
  put(ctx.level); put(ctx.class); put(noData and "" or L.dataVersion)
  put(p and p.key); put(p and p.label); put(p and p.version); put(p and p.role)
  -- The weights follow your spent talents too: a sum over the names stands for all of them.
  local w = 0
  for key, v in pairs(p and p.weights or {}) do w = w + v * (#key + key:byte(1) + key:byte(#key) * 3) end
  for key, v in pairs(p and p.weapon or {}) do
    if type(v) == "number" then w = w + v * (#key + key:byte(1) * 3 + key:byte(#key)) end
  end
  put(string.format("%.3f", w))
  if pr then
    put(pr.armor); put(pr.armorKnown)
    local w = 0
    for sub in pairs(pr.weapons or {}) do w = w + (tonumber(sub) or 0) * 7 + 1 end
    put(w)
  end
  -- Skills and standings open gear up too.
  local sum = 0
  for _, t in pairs({ ctx.professions or nil, ctx.reputation or nil }) do
    for name, v in pairs(t) do sum = sum + (tonumber(v) or 0) * (type(name) == "number" and name or #name + name:byte(1)) end
  end
  put(sum)
  for _, slot in ipairs(L.slotOrder) do
    local it = s.slots and s.slots[slot]
    put(it and (it.key or it.id) or "-")
  end
  -- Changing between a two-hander and two hands counts the best partner in your bags.
  for _, hand in ipairs({ 16, 17 }) do
    local partner = L.bagPartner and L.bagPartner(ctx, hand, {})
    put(partner and partner.item.key or "-")
  end
  for i = n + 1, #sigParts do sigParts[i] = nil end
  return table.concat(sigParts, "|")
end

-- Every conclusive upgrade in your bags, best first.
function E.candidates()
  local out = {}
  if db().noEquipCard then return out end
  local s = L.snapshot()
  if not s.bagsKnown or not s.equipmentKnown then return out end
  local ctx = L.context()
  local saved = skips()
  local sig = E.signature(ctx, s)
  if sig ~= E.compareSig then E.compareSig = sig; E.compared = {} end
  local compared = E.compared
  for key in pairs(compared) do
    if not (s.bagLinks and s.bagLinks[key]) then compared[key] = nil end
  end
  for key, n in pairs(s.bagLinks or {}) do
    if n > 0 and not E.skipped[key] and not saved[key] then
      local it = L.item(key)
      if it and it.state ~= "loading" and it.slot and #L.slotsFor(it.slot) > 0
        and not (it.classID == 2 and (it.subclassID == 20 or it.subclassID == 14)) then
        local was = compared[key]
        local r
        -- the same read, or a new read of the same item that read the same (a stable item stays
        -- one table; any other is read again at each refresh)
        local same = was and (was.it == it or (was.name == it.name and was.state == it.state
          and was.stats == (it.complete and it.complete.stats) and was.level == it.level))
        if same then
          r = was.r
        else
          r = L.compare(it, ctx)
          E.compareRuns = E.compareRuns + 1
          compared[key] = { it = it, r = r, name = it.name, state = it.state,
            stats = it.complete and it.complete.stats, level = it.level }
        end
        local slot = r.replacedSlots and r.replacedSlots[1]
        if r.verdict == "upgrade" and r.confidence == "complete" and slot
          and (r.eligibility == "yes" or onlySkillCheck(r)) then
          out[#out + 1] = { key = key, item = it, r = r, slot = slot, gain = r.percent or r.slotPercent or 0 }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.key < b.key
  end)
  return out
end

local card, nowButton
local function place()
  local p = db().equipCardPos
  card:ClearAllPoints()
  if type(p) == "table" and type(p[1]) == "string" and type(p[2]) == "string" and type(p[3]) == "number" and type(p[4]) == "number" then
    card:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  else
    card:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 300)
  end
end

local function text(parent, font, x, y, w)
  local fs = parent:CreateFontString(nil, "OVERLAY", font)
  fs:SetPoint("TOPLEFT", x, y)
  fs:SetWidth(w)
  fs:SetJustifyH("LEFT")
  return fs
end

local function make()
  card = A.frame("Frame", "LevelingCodexEquipCard", UIParent)
  card:SetSize(WIDTH, 130)
  card:SetFrameStrata("DIALOG")
  card:SetClampedToScreen(true)
  card:EnableMouse(true)
  card:SetMovable(true)
  card:RegisterForDrag("LeftButton")
  card:SetScript("OnDragStart", function(self) self:StartMoving() end)
  card:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local p, _, r, x, y = self:GetPoint(1)
    db().equipCardPos = { p, r, x, y }
  end)
  card:Hide()
  A.cardChrome(card)
  card.label = card:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  card.label.codexHead = 12
  card.label:SetPoint("TOPLEFT", 12, -10)
  card.label:SetText("GEAR UPGRADE IN YOUR BAGS")
  card.count = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  card.count:SetPoint("TOPRIGHT", -12, -10)
  card.ring = card:CreateTexture(nil, "BORDER")
  card.ring:SetPoint("TOPLEFT", 11, -27)
  card.ring:SetSize(40, 40)
  card.icon = card:CreateTexture(nil, "ARTWORK")
  card.icon:SetPoint("TOPLEFT", 13, -29)
  card.icon:SetSize(36, 36)
  card.iconHit = CreateFrame("Button", nil, card)
  card.iconHit:SetPoint("TOPLEFT", 11, -27)
  card.iconHit:SetSize(40, 40)
  card.iconHit:SetScript("OnEnter", function(self) if E.current then L.showItemTooltip(self, E.current.key, "ANCHOR_TOP") end end)
  card.iconHit:SetScript("OnLeave", function(self) L.hideItemTooltip(self) end)
  card.name = text(card, "GameFontHighlight", 60, -28, WIDTH - 72)
  card.name:SetWordWrap(false)
  card.gain = text(card, "GameFontHighlightSmall", 60, -46, WIDTH - 72)
  card.gain:SetWordWrap(false)
  card.replaces = text(card, "GameFontDisableSmall", 60, -60, WIDTH - 72)
  card.replaces:SetWordWrap(false)
  card.stats = text(card, "GameFontHighlightSmall", 12, -76, WIDTH - 24)
  card.note = text(card, "GameFontDisableSmall", 12, -92, WIDTH - 24)
  card.equip = A.button(card, 150, 22)
  card.equip:SetPoint("BOTTOMLEFT", 12, 10)
  card.equip:SetLabel("Equip")
  card.equip.codexLabel = "Equip upgrade"
  card.equip.tipTitle = "Equip"
  card.equip.tipText = "Put it on now. A key binding (Equip the suggested upgrade) and /codex equip do the same."
  card.equip:SetScript("OnClick", function() E.equip() end)
  card.skip = A.button(card, 140, 22)
  card.skip:SetPoint("BOTTOMRIGHT", -12, 10)
  card.skip:SetLabel("Not now")
  card.skip.codexLabel = "Skip upgrade"
  card.skip.tipTitle = "Not now"
  card.skip.tipText = "The card won't offer this item again on this character. It stays in your bags."
  card.skip:SetScript("OnClick", function() E.skip() end)
  place()
end

function E.hide()
  if card then card:Hide() end
end

-- Draw the best candidate, or hide. Waits out combat; a skipped or equipped item leaves the list.
function E.refresh()
  if db().noEquipCard then E.list = {}; E.current = nil; E.hide(); return end
  if inCombat() or (UnitIsDeadOrGhost and call(UnitIsDeadOrGhost, "player")) then E.hide(); return end
  local list = E.candidates()
  E.list = list
  local c = list[1]
  E.current = c
  if not c then E.hide(); return end
  if not card then make() end
  local bag, slot, link, bound = findInBags(c.key)
  c.link, c.bound = link, bound
  ns.art.paintCard(card)
  local it, r = c.item, c.r
  ns.setIcon(card.icon, it.icon)
  local q = it.quality or 1
  local qr, qg, qb = call(GetItemQualityColor, q)
  card.ring:SetColorTexture(qr or 0.72, qg or 0.58, qb or 0.3, 0.95)
  card.name:SetText(ns.plain(it.name or "Item"))
  card.name:SetTextColor(qr or 1, qg or 1, qb or 1)
  local where = L.slotNames[c.slot] or "Gear"
  if c.slot == 16 and it.slot == "INVTYPE_2HWEAPON" then where = "Both hands" end
  local old = r.baseline and r.baseline[1]
  if old and r.percent then
    card.gain:SetText(string.format("%s: +%d%% to your gear", where, math.max(1, math.floor(r.percent + 0.5))))
  elseif old then
    card.gain:SetText(where .. ": an upgrade for your build")
  else
    card.gain:SetText(where .. ": fills an empty slot")
  end
  card.gain:SetTextColor(0.5, 0.86, 0.5)
  card.replaces:SetText(old and ("Replaces " .. ns.plain(old.name or "your item")) or "Nothing worn there now")
  card.stats:SetText(statLine(r))
  local notes = {}
  local bn = bindNote(c)
  if bn then notes[#notes + 1] = bn end
  if r.estimate and r.notes and r.notes[1] then notes[#notes + 1] = ns.plain(r.notes[1]) end
  card.note:SetText(table.concat(notes, "\n"))
  local noteH = #notes > 0 and (card.note:GetStringHeight() or 12) + 4 or 0
  local statsH = card.stats:GetText() ~= "" and 16 or 0
  card.note:ClearAllPoints()
  card.note:SetPoint("TOPLEFT", 12, -76 - statsH)
  card:SetHeight(76 + statsH + noteH + 40)
  card.count:SetText(#list > 1 and ("1 of " .. #list) or "")
  local waiting = E.pending and E.pending.key == c.key
  card.equip:SetLabel(waiting and "Equipping..." or "Equip")
  card.iconHit.codexLabel = "Upgrade " .. ns.plain(it.name or "")
  -- Auto-equip: once per item, never a binds-when-equipped one (the game's popup is the player's).
  if db().equipAuto and not E.pending and not E.autoTried[c.key] and not bindNote(c) then
    E.autoTried[c.key] = true
    E.told[c.key] = true
    E.autoEquips = (E.autoEquips or 0) + 1
    E.equip()
    return
  end
  if not E.told[c.key] then
    E.told[c.key] = true
    say("Gear upgrade in your bags: " .. ns.plain(it.name or "item") .. " (" .. where .. "). Equip it from the card or with /codex equip.")
  end
  if not card:IsShown() then E.shown = E.shown + 1 end
  card:Show()
end

local function finish(p, ok, why)
  if E.pending ~= p then return end
  E.pending = nil
  if ok then
    E.last = "equipped " .. p.name
    say("Equipped " .. p.name .. " (" .. p.where .. ").")
  elseif why then
    E.last = "failed " .. p.name .. ": " .. why
    E.skipped[p.key] = true
    say(why)
  else
    E.last = "waited on " .. p.name
  end
  E.refresh()
end

-- Did it land? The equipped slot holds it, or the bags no longer do.
local function check(p)
  if E.pending ~= p then return end
  local worn = L.itemKey(call(GetInventoryItemLink, "player", p.slot) or "")
  if worn == p.key or not findInBags(p.key) then finish(p, true) return true end
end

function E.equip()
  if inCombat() then say("Equip it once the fight is over: the card comes back then."); return end
  local c = E.current
  if not c then
    E.refresh(); c = E.current
    if not c then say("No gear upgrades in your bags right now."); return end
  end
  if E.pending and E.pending.key == c.key then return end
  local bag, slot, link, bound = findInBags(c.key)
  if not bag then E.refresh(); return end
  local fn = (C_Item and C_Item.EquipItemByName) or EquipItemByName
  local p = { key = c.key, name = ns.plain(c.item.name or "item"), slot = c.slot,
    where = L.slotNames[c.slot] or "gear", bind = not bound and select(14, ns.itemInfo(link)) == 2 }
  if type(fn) == "function" then
    if not pcall(fn, link, c.slot) then say("The game refused to equip " .. p.name .. ": right-click it in your bags."); return end
  else
    local pick = C_Container and C_Container.PickupContainerItem or PickupContainerItem
    if type(pick) ~= "function" or type(EquipCursorItem) ~= "function" then
      say("This client can't equip from an add-on: right-click " .. p.name .. " in your bags."); return
    end
    pcall(pick, bag, slot)
    pcall(EquipCursorItem, c.slot)
    if call(CursorHasItem) then call(ClearCursor) end
  end
  E.pending = p
  E.equips = (E.equips or 0) + 1
  if card then card.equip:SetLabel("Equipping...") end
  if check(p) then return end
  ns.after(p.bind and E.BIND_WAIT or E.WAIT, function()
    if E.pending ~= p or check(p) then return end
    -- A bind popup left unanswered (or declined) is the player's choice, not a failure.
    if p.bind then finish(p, false) else finish(p, false, "The game didn't equip " .. p.name .. ": right-click it in your bags.") end
  end)
end

function E.skip()
  local c = E.current
  if not c then E.hide(); return end
  local s = skips()
  local n = 0
  for _ in pairs(s) do n = n + 1 end
  if n >= E.SKIP_KEEP then for k in pairs(s) do s[k] = nil; break end end
  s[c.key] = true
  E.skipped[c.key] = true
  E.refresh()
end

-- /codex equip [reset]: equip the card's item; reset = offer the items you passed over again.
function E.slash(rest)
  rest = (rest or ""):lower():match("^%s*(.-)%s*$")
  if rest == "reset" then
    ns.charDB().equipSkip = {}
    E.skipped = {}
    say("Skipped upgrades will be offered again.")
    E.refresh()
    return
  end
  E.equip()
end

function E.debugLines()
  local n = 0
  for _ in pairs(skips()) do n = n + 1 end
  return { string.format("equip card: %s, auto-equip %s (%d), %d candidate(s), shown %d time(s), %d equip(s), %d skipped; last: %s",
    db().noEquipCard and "off" or "on", db().equipAuto and "on" or "off", E.autoEquips or 0, #E.list, E.shown, E.equips or 0, n, tostring(E.last or "none")) }
end
ns.lootEquipDebugLines = E.debugLines

-- The key binding's button (CLICK LevelingCodexEquipNow:LeftButton): a hidden plain button.
nowButton = CreateFrame("Button", "LevelingCodexEquipNow", UIParent)
nowButton:Hide()
nowButton:SetScript("OnClick", function() E.equip() end)

L.subscribe(function()
  if E.pending then check(E.pending) end
  E.refresh()
end)
local events = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_REGEN_DISABLED", "EQUIP_BIND_CONFIRM" }) do pcall(events.RegisterEvent, events, ev) end
if ns.perfWatch then ns.perfWatch(events, "LootEquip.lua") end
events:SetScript("OnEvent", function(_, ev)
  if ev == "PLAYER_REGEN_DISABLED" then E.hide()
  elseif ev == "EQUIP_BIND_CONFIRM" and E.pending then E.pending.bind = true end
end)
