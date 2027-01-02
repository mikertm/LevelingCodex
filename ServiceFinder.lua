-- ServiceFinder.lua: the step window's Find button. The arrow leads to the nearest repair, vendor,
-- innkeeper, mailbox, trainer, bank... of your faction on your continent, as a side trip
-- (QuestGuide.lua's ns.pointArrowTo), until you talk to it, a minute after arriving, or you pick
-- again. Picking the same service again while the arrow leads there takes the next closest one.
-- Data: QuestServiceData.lua (generated from the quest database records), QuestFlightData.lua's
-- flight points, and services you use yourself (`db.serviceSeen`): the records have no NPCs for
-- Forever's new zones, so the Codex learns them as you visit.
local _, ns = ...
local Q = ns.quests
local try = Q.try
local SF = {}
ns.services = SF

local TRACK = "Interface\\Minimap\\Tracking\\"
SF.SEEN_MAX = 400       -- services you used yourself, kept
SF.SAME_SPOT = 3        -- % of the map: a learned service this close to a known one is the same NPC
SF.LIST = 5             -- how many of each service the menu and the cycle look at

-- Every service the menu can offer. `has` = a letter of the data's services, `teaches` = what a
-- trainer teaches ("CLASS" = yours), `classes` = who sees it, `minLevel` = from what level.
SF.KINDS = {
  { key = "repair", label = "Repair", has = "R", icon = TRACK .. "Repair", alt = "Trade_BlackSmithing",
    tip = "Mend your gear (armorers and weaponsmiths)." },
  { key = "vendor", label = "Vendor", has = "V", icon = "Interface\\GossipFrame\\VendorGossipIcon", alt = "INV_Misc_Coin_02",
    tip = "Any merchant: sell your junk, buy the basics." },
  { key = "food", label = "Food and drink", has = "F", icon = TRACK .. "Food", alt = "INV_Misc_Food_14",
    tip = "Innkeepers, bakers, butchers and food and drink merchants." },
  { key = "inn", label = "Innkeeper", has = "I", icon = TRACK .. "Innkeeper", alt = "INV_Misc_Rune_01",
    tip = "Set your hearthstone here; rest for rested XP." },
  { key = "mail", label = "Mailbox", mailbox = true, icon = TRACK .. "Mailbox", alt = "INV_Letter_15" },
  { key = "flight", label = "Flight master", flight = true, icon = TRACK .. "FlightMaster", alt = "Ability_Mount_Gryphon_01" },
  { key = "class", label = "Class trainer", teaches = "CLASS", icon = TRACK .. "Class", alt = "INV_Misc_Book_09",
    tip = "Your class's trainer: new spells and ranks." },
  { key = "professions" }, -- one row per profession you've learned (Professions.lua), put in by kinds()
  { key = "weapon", label = "Weapon master", teaches = "WEAPON", icon = "Interface\\Icons\\INV_Sword_04",
    alt = "INV_Sword_04", tip = "Learn new weapon skills (swords, axes, staves...)." },
  { key = "riding", label = "Riding trainer", teaches = "RIDING", minLevel = 38, icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
    alt = "Ability_Mount_RidingHorse", tip = "Riding skill for your first mount." },
  { key = "pet", label = "Pet trainer", teaches = "PET", classes = { HUNTER = true }, icon = "Interface\\Icons\\Ability_Hunter_BeastTraining",
    alt = "Ability_Hunter_BeastTraining" },
  { key = "stable", label = "Stable master", has = "S", classes = { HUNTER = true }, icon = TRACK .. "StableMaster",
    alt = "Ability_Hunter_BeastCall" },
  { key = "reagents", label = "Reagents", has = "G", icon = TRACK .. "Reagents", alt = "INV_Misc_Dust_02",
    classes = { MAGE = true, PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true, WARLOCK = true } },
  { key = "poisons", label = "Poisons", has = "O", classes = { ROGUE = true }, icon = TRACK .. "Poisons", alt = "Trade_BrewPoison" },
  { key = "general", label = "General goods", has = "N", icon = "Interface\\Icons\\INV_Misc_Bag_09", alt = "INV_Misc_Bag_09",
    tip = "Bags, thread, vials, flux and other trade goods." },
  { key = "bank", label = "Bank", has = "B", icon = TRACK .. "Banker", alt = "INV_Misc_Bag_10_Blue" },
  { key = "auction", label = "Auction house", has = "A", icon = TRACK .. "Auctioneer", alt = "INV_Misc_Coin_01" },
}

local function classToken()
  local _, token = try(UnitClass, "player")
  return token
end

local function factionLetter()
  local f = try(UnitFactionGroup, "player")
  return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end

local function playerLevel() return tonumber(try(UnitLevel, "player")) or 1 end

local zoneNames = {}
function SF.zoneName(map)
  if zoneNames[map] == nil then
    local info = try(C_Map and C_Map.GetMapInfo, map)
    zoneNames[map] = type(info) == "table" and type(info.name) == "string" and Q.plain(ns.enMap(info.name, map)) or false
  end
  return zoneNames[map] or nil
end

local function seenDB()
  local db = ns.db()
  if type(db.serviceSeen) ~= "table" then db.serviceSeen = {} end
  return db.serviceSeen
end

-- The professions you've learned that have a trainer: { key, name, icon }.
local function learnedProfessions()
  local out = {}
  if not (ns.PROF_ORDER and ns.profSkill) then return out end
  for _, key in ipairs(ns.PROF_ORDER) do
    local rank = ns.profSkill(key)
    local P = ns.P and ns.P[key]
    if rank and P then out[#out + 1] = { key = key, name = P.name, icon = P.icon } end
  end
  return out
end

-- The services this character is offered, in menu order.
function SF.kinds()
  local token, level, out = classToken(), playerLevel(), {}
  for _, k in ipairs(SF.KINDS) do
    if k.key == "professions" then
      for _, p in ipairs(learnedProfessions()) do
        out[#out + 1] = { key = "prof:" .. p.key, label = Q.plain(p.name) .. " trainer", teaches = p.key,
          icon = p.icon and ns.iconPath(p.icon), alt = p.icon, tip = "Train your next rank and recipes." }
      end
    elseif (not k.classes or (token and k.classes[token])) and (not k.minLevel or level >= k.minLevel) then
      if k.key == "class" and ns.CLASS_NAME then
        local copy = {}
        for f, v in pairs(k) do copy[f] = v end
        copy.label = Q.plain(ns.CLASS_NAME) .. " trainer"
        out[#out + 1] = copy
      else
        out[#out + 1] = k
      end
    end
  end
  return out
end

function SF.kind(key)
  if type(key) ~= "string" then return end
  key = key:lower()
  for _, k in ipairs(SF.kinds()) do
    if k.key:lower() == key or k.label:lower() == key or k.label:lower():find(key, 1, true) == 1 then return k end
  end
end

local function matches(kind, services, teaches, token)
  if kind.has then return services:find(kind.has, 1, true) ~= nil end
  if kind.teaches then
    return services:find("T", 1, true) ~= nil and teaches == (kind.teaches == "CLASS" and token or kind.teaches)
  end
end

-- Every place of a service for your faction: { name, map, x, y }. Kept per service until the Codex
-- learns a new one (the menu measures them every second).
local placeCache = {}
function SF.places(kind)
  local cached = placeCache[kind.key]
  if not cached then
    cached = SF.collect(kind)
    placeCache[kind.key] = cached
  end
  return cached
end

function SF.collect(kind)
  local letter, token, out = factionLetter(), classToken(), {}
  local function ours(faction) return not letter or faction:find(letter, 1, true) ~= nil end
  if kind.mailbox then
    for map, spots in pairs(ns.serviceMailboxes or {}) do
      for i = 1, #spots - 1, 2 do out[#out + 1] = { name = "Mailbox", map = map, x = spots[i], y = spots[i + 1] } end
    end
  elseif kind.flight then
    for id, n in pairs(ns.questFlightNodes or {}) do
      -- (Nighthaven's own fliers only take druids)
      local flies = token == "DRUID" or not (Q.DRUID_FLIERS and Q.DRUID_FLIERS[id])
      if flies and type(n) == "table" and type(n[1]) == "string" and ours(n[2] or "AH") and type(n[6]) == "table" and #n[6] > 0 then
        local place = Q.plain((n[1]:match("^[^,]+")))
        out[#out + 1] = { name = place .. " flight master", map = n[3], x = n[4], y = n[5] }
      end
    end
  else
    for _, r in ipairs(ns.serviceNPCs or {}) do
      if ours(r[5]) and matches(kind, r[6], r[7], token) then
        out[#out + 1] = { name = r[1], map = r[2], x = r[3], y = r[4] }
      end
    end
  end
  for _, s in pairs(seenDB()) do
    if type(s) == "table" and type(s.name) == "string" and s.map and s.x and ours(s.faction or "AH") then
      if (kind.mailbox and s.mailbox) or (not kind.mailbox and not kind.flight and type(s.services) == "string"
          and matches(kind, s.services, s.teaches, token)) then
        out[#out + 1] = { name = s.name, map = s.map, x = s.x, y = s.y, learned = true }
      end
    end
  end
  return out
end

-- The closest places of a service on your continent, nearest first (at most n), each with `yards`
-- and `zone`; nil and why when there's none or the Codex can't tell where you are.
function SF.nearest(kind, n)
  local map, x, y = Q.position()
  if not (map and x) then return nil, "The Codex can't tell where you are here." end
  local here = { map = map, x = x, y = y }
  if not (Q.worldYards and Q.worldYards(here, here)) then
    return nil, "The Codex has no map of where you are (inside a dungeon or a building)."
  end
  local found = {}
  for _, p in ipairs(SF.places(kind)) do
    p.yards = Q.worldYards(here, p)
    if p.yards then found[#found + 1] = p end
  end
  if #found == 0 then return nil, "No " .. kind.label:lower() .. " known on this continent for your faction." end
  table.sort(found, function(a, b) return a.yards < b.yards end)
  local out = {}
  for i = 1, math.min(n or SF.LIST, #found) do
    local p = found[i]
    p.zone = SF.zoneName(p.map)
    out[i] = p
  end
  return out
end

local function yardsText(yards)
  if not yards then return "" end
  if yards >= 1760 then return string.format("%.1f mi", yards / 1760) end
  return math.floor(yards / 5 + 0.5) * 5 .. " yd"
end
SF.yardsText = yardsText

-- What the arrow leads to now, when it's one of ours: { kind, place, index }.
SF.active = nil

function SF.current()
  local a, e = SF.active, ns.questErrand and ns.questErrand()
  if a and e and e.npc == a.place.name and e.map == a.place.map and e.x == a.place.x and e.y == a.place.y then return a end
  SF.active = nil
end

-- Point the arrow at the nearest place of a service; again while it leads there: the next closest.
function SF.find(key)
  local kind = type(key) == "table" and key or SF.kind(key)
  if not kind then
    ns.sayAs("quests", "there's no such service to find. Try: " .. SF.kindList() .. ".")
    return false
  end
  if kind.flight and not ns.pointArrowTo then return false end
  local list, why = SF.nearest(kind)
  if not list then
    ns.sayAs("quests", Q.plain(why))
    return false, why
  end
  -- Again while the arrow leads to one of these: the next in the list (you may have moved: the
  -- list is measured from where you stand now).
  local function key(p) return p.name .. "@" .. p.map .. "@" .. p.x .. "," .. p.y end
  local cur, index = SF.current(), 1
  local at
  -- a new closest one (you walked on, or the Codex learned one) starts the list again
  local same = cur and cur.kind == kind.key and cur.first == key(list[1])
  for i, p in ipairs(same and list or {}) do
    if p.name == cur.place.name and p.map == cur.place.map and p.x == cur.place.x and p.y == cur.place.y then at = i end
  end
  if at then
    index = at % #list + 1
    if #list == 1 then
      ns.sayAs("quests", Q.plain("that is the only " .. kind.label:lower() .. " the Codex knows nearby."))
      return true
    end
  end
  local p = list[index]
  local place = { name = p.name, map = p.map, x = p.x, y = p.y, zone = p.zone,
    label = kind.label .. ": " .. p.name, hint = index > 1 and " (the next closest)" or nil,
    back = " Pick it again for the next closest; right-click Find to go back to your " .. (ns.questErrand and ns.questErrand() and (ns.questErrand().farm and "farm" or ns.questErrandBack()) or "step") .. "." }
  SF.active = { kind = kind.key, place = place, index = index, label = kind.label, first = key(list[1]) }
  ns.pointArrowTo(place, kind.label:lower())
  SF.refreshMenu()
  return true
end

-- Back to the step (the Find button's right-click, the menu's first row).
-- Ends the side trip: back to the farm loop it was made from, else to the step (`all`: always the step).
function SF.stop(all)
  if ns.questErrand and ns.questErrand() and ns.pointArrowTo then
    if all == true then ns.questErrand().resume = nil end
    ns.pointArrowTo(nil)
  end
  SF.active = nil
  SF.refreshMenu()
end

function SF.kindList()
  local names = {}
  for _, k in ipairs(SF.kinds()) do names[#names + 1] = k.label:lower() end
  return table.concat(names, ", ")
end

-- /codex find [service]: the menu by the step window, or that service at once.
function SF.slash(rest)
  rest = type(rest) == "string" and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
  if rest == "" then
    if not SF.toggleMenu() then ns.sayAs("quests", "/codex find <service>: " .. SF.kindList() .. ".") end
    return
  end
  if rest == "off" or rest == "back" or rest == "stop" then return SF.stop() end
  SF.find(rest)
end

---------------------------------------------------------------------------------------------------
-- Services you use yourself: an NPC (or a mailbox) where you stand, kept unless the records have it.

local function knownNear(name, map, x, y)
  for _, r in ipairs(ns.serviceNPCs or {}) do
    if r[1] == name and r[2] == map then return true end
  end
  if name == "Mailbox" then
    local spots = ns.serviceMailboxes and ns.serviceMailboxes[map] or {}
    for i = 1, #spots - 1, 2 do
      if math.abs(spots[i] - x) < SF.SAME_SPOT and math.abs(spots[i + 1] - y) < SF.SAME_SPOT then return true end
    end
  end
end

function SF.learn(services, teaches, mailbox)
  local map, x, y = Q.position()
  if not (map and x) then return end
  local name = mailbox and "Mailbox" or Q.plain(ns.unitName("npc") or "")
  if not mailbox and (try(UnitExists, "npc") == false or name == Q.plain(try(UnitName, "player") or "")) then return end
  if name == "" or knownNear(name, map, x, y) then return end
  local seen, key = seenDB(), name .. "@" .. map
  if mailbox then key = key .. string.format("@%d,%d", math.floor(x / SF.SAME_SPOT), math.floor(y / SF.SAME_SPOT)) end
  local s = seen[key]
  if not s then
    local count = 0
    for _ in pairs(seen) do count = count + 1 end
    if count >= SF.SEEN_MAX then return end
    s = { name = name, map = map, services = "", faction = factionLetter() or "AH", mailbox = mailbox or nil }
    seen[key] = s
  end
  s.x, s.y = math.floor(x * 10 + 0.5) / 10, math.floor(y * 10 + 0.5) / 10
  for letter in (services or ""):gmatch(".") do
    if not s.services:find(letter, 1, true) then s.services = s.services .. letter end
  end
  if teaches then s.teaches = teaches end
  placeCache = {}
end

local frame = CreateFrame("Frame")
local LEARN = {
  MERCHANT_SHOW = function()
    SF.learn(try(CanMerchantRepair) and "VR" or "V")
  end,
  TRAINER_SHOW = function()
    -- the services can arrive a moment after the event: a weapon master or riding trainer must
    -- never be filed as your class trainer, so it's learned only once it can tell what it teaches
    local function look(tries)
      local kind = ns.trainerKind and ns.trainerKind()
      if kind then
        SF.learn("T", kind == "CLASS" and classToken() or kind)
      elseif tries > 0 then
        ns.after(0.5, function() look(tries - 1) end)
      end
    end
    look(4)
  end,
  BANKFRAME_OPENED = function() SF.learn("B") end,
  AUCTION_HOUSE_SHOW = function() SF.learn("A") end,
  PET_STABLE_SHOW = function() SF.learn("S") end,
  HEARTHSTONE_BOUND = function() SF.learn("I") end,
  MAIL_SHOW = function() SF.learn(nil, nil, true) end,
}
-- Talking to the place the arrow led to ends the side trip (QuestGuide.lua handles gossip, quest,
-- vendor and trainer windows).
local REACHED = { BANKFRAME_OPENED = true, AUCTION_HOUSE_SHOW = true, PET_STABLE_SHOW = true, MAIL_SHOW = true,
  TAXIMAP_OPENED = true }

function ns.startServiceFinder()
  for ev in pairs(LEARN) do pcall(frame.RegisterEvent, frame, ev) end
  for ev in pairs(REACHED) do pcall(frame.RegisterEvent, frame, ev) end
  if ns.perfWatch then ns.perfWatch(frame, "ServiceFinder.lua") end
  frame:SetScript("OnEvent", function(_, event)
    if LEARN[event] then pcall(LEARN[event]) end
    if REACHED[event] and ns.questErrandReached then ns.questErrandReached() end
    SF.current()
    if SF.menu and SF.menu:IsShown() then SF.refreshMenu() end
  end)
end

---------------------------------------------------------------------------------------------------
-- The menu: a card above the step window's Find button, a row per service with the closest one.

local ROW, WIDTH, PAD = 22, 300, 8
local menu, rows = nil, {}

local function paintIcon(tex, kind)
  if kind.icon and ns.art.hasFile(kind.icon) then
    tex:SetTexture(kind.icon)
    tex:SetTexCoord(0, 1, 0, 1)
  else
    ns.setIcon(tex, kind.alt)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
end

local function rowAt(i)
  if rows[i] then return rows[i] end
  local r = CreateFrame("Button", nil, menu)
  r:SetSize(WIDTH - 2 * PAD, ROW)
  r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  r.hl = r:CreateTexture(nil, "HIGHLIGHT")
  r.hl:SetAllPoints()
  r.hl:SetColorTexture(1, 1, 1, 0.1)
  r.lit = r:CreateTexture(nil, "BACKGROUND")
  r.lit:SetAllPoints()
  r.icon = r:CreateTexture(nil, "ARTWORK")
  r.icon:SetSize(16, 16)
  r.icon:SetPoint("LEFT", 2, 0)
  r.label = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  r.label:SetPoint("LEFT", 24, 0)
  r.label:SetJustifyH("LEFT")
  r.where = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  r.where:SetPoint("RIGHT", -4, 0)
  r.where:SetJustifyH("RIGHT")
  try(r.where.SetWordWrap, r.where, false)
  r:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tipTitle or "")
    if self.tipText then GameTooltip:AddLine(self.tipText, 0.85, 0.85, 0.85, true) end
    for _, line in ipairs(self.tipLines or {}) do GameTooltip:AddLine(line, 0.7, 0.7, 0.7) end
    GameTooltip:Show()
  end)
  r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  rows[i] = r
  return r
end

local function build()
  if menu then return menu end
  menu = ns.art.frame("Frame", "LevelingCodexServiceMenu", UIParent)
  menu:SetFrameStrata("DIALOG")
  menu:SetClampedToScreen(true)
  menu:EnableMouse(true)
  menu:SetSize(WIDTH, 60)
  menu:Hide()
  menu.title = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  menu.title:SetPoint("TOPLEFT", PAD + 2, -PAD)
  menu.title:SetText("FIND THE NEAREST")
  menu.title.codexHead = 12
  menu.close = ns.art.iconButton(menu, ns.art.FILES.closeUp, "x")
  menu.close:SetSize(18, 18)
  if menu.close.icon then menu.close.icon:SetSize(16, 16) end
  menu.close:SetPoint("TOPRIGHT", -4, -4)
  menu.close.codexLabel, menu.close.tipTitle = "Close", "Close"
  menu.close:SetScript("OnClick", function() menu:Hide() end)
  menu.foot = menu:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  menu.foot:SetWidth(WIDTH - 2 * PAD)
  menu.foot:SetJustifyH("LEFT")
  menu.elapsed = 0
  menu:SetScript("OnUpdate", function(self, elapsed)
    self.elapsed = self.elapsed + (tonumber(elapsed) or 0)
    if self.elapsed >= 1 then SF.refreshMenu() end -- distances follow you
  end)
  if ns.closeWithEsc then ns.closeWithEsc(menu) end
  -- the controller: D-pad between the rows, A picks, B closes (it's opened on purpose and closes after a pick)
  if ns.gamepad and ns.gamepad.attach then
    ns.gamepad.attach(menu, { focusables = ns.gamepad.autoFocusables(menu) })
  end
  SF.menu = menu
  return menu
end

function SF.refreshMenu()
  if not (menu and menu:IsShown()) then return end
  menu.elapsed = 0
  ns.art.paintCard(menu)
  local C = ns.C
  menu.title:SetTextColor(ns.rgba(C.gold))
  local cur = SF.current()
  local y, n = 28, 0
  local function add(label, where, icon, lit, onClick, tipTitle, tipText, tipLines, codex)
    n = n + 1
    local r = rowAt(n)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", PAD, -y)
    r.label:SetText(label)
    r.where:SetText(where or "")
    r.where:SetWidth(WIDTH - 2 * PAD - 30 - math.ceil(tonumber(try(r.label.GetStringWidth, r.label)) or 100) - 12)
    if icon then paintIcon(r.icon, icon); r.icon:Show() else r.icon:Hide() end
    r.lit:SetColorTexture(C.gold[1], C.gold[2], C.gold[3], lit and 0.18 or 0)
    r.label:SetTextColor(ns.rgba(lit and C.gold or C.light))
    r.tipTitle, r.tipText, r.tipLines, r.codexLabel = tipTitle, tipText, tipLines, codex
    r:SetScript("OnClick", onClick)
    r:Show()
    y = y + ROW
  end
  if ns.questErrand and ns.questErrand() then
    if ns.questErrandBack() == "farm" then
      add("Back to my farm", nil, { icon = "Interface\\Icons\\INV_Misc_Coin_02", alt = "INV_Misc_Coin_02" }, false,
        function() SF.stop(); menu:Hide() end, "Back to my farm", "The arrow leads round the farm's spawn spots again.", nil, "Back to my farm")
    end
    add("Back to my step", nil, { icon = "Interface\\QuestFrame\\UI-QuestLog-BookIcon", alt = "INV_Misc_Book_08" }, false,
      function() SF.stop(true); menu:Hide() end, "Back to my step", "The arrow leads to your guide step again.", nil, "Back to my step")
    y = y + 4
  end
  for _, kind in ipairs(SF.kinds()) do
    local list, why = SF.nearest(kind, 3)
    local first = list and list[1]
    local lit = cur and cur.kind == kind.key
    local where = first and (yardsText(first.yards) .. "  " .. Q.plain(first.name)) or "none nearby"
    if lit then where = "leading" .. (cur.index > 1 and (" (#" .. cur.index .. ")") or "") .. "  " .. Q.plain(cur.place.name) end
    local lines = {}
    for i, p in ipairs(list or {}) do
      lines[#lines + 1] = i .. ". " .. Q.plain(p.name) .. " - " .. yardsText(p.yards) .. (p.zone and (", " .. p.zone) or "")
    end
    if not list then lines[1] = why end
    add(kind.label, where, kind, lit, function(_, mouse)
      if mouse == "RightButton" then SF.stop() return end
      if SF.find(kind) and not try(IsShiftKeyDown) then menu:Hide() end
    end, kind.label, kind.tip, lines, "Find " .. kind.label)
  end
  for i = n + 1, #rows do rows[i]:Hide() end
  menu.foot:ClearAllPoints()
  menu.foot:SetPoint("TOPLEFT", PAD + 2, -(y + 4))
  menu.foot:SetText("Pick a service again for the next closest. Right-click Find: go back.")
  menu:SetHeight(y + 12 + math.ceil(tonumber(try(menu.foot.GetStringHeight, menu.foot)) or 12) + PAD)
  ns.skinSupport.fonts(menu)
end

-- Open or close the menu above `anchor` (the Find button), else beside the step window. False when
-- there's nowhere to show it (no step window).
function SF.toggleMenu(anchor)
  build()
  if menu:IsShown() then menu:Hide() return true end
  anchor = anchor or SF.button
  if not (anchor and anchor:IsVisible()) then return false end
  menu:ClearAllPoints()
  local top = tonumber(try(anchor.GetTop, anchor)) or 0
  local screen = tonumber(try(UIParent.GetHeight, UIParent)) or 768
  if top > screen / 2 then
    menu:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 0, -4)
  else
    menu:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 0, 4)
  end
  menu:Show()
  SF.refreshMenu()
  if ns.gamepad then ns.gamepad.refresh(menu) end
  return true
end

function SF.hideMenu() if menu then menu:Hide() end end

-- The step window's button: QuestGuide.lua makes it and calls this each refresh.
function SF.paintButton(b)
  SF.button = b
  local leading = SF.current() ~= nil or (ns.questErrand and ns.questErrand() ~= nil)
  if b.glowTex then b.glowTex:SetShown(leading) end
  local cur = SF.current()
  b.tipTitle = cur and ("Leading to " .. Q.plain(cur.place.name)) or "Find the nearest..."
  b.tipText = cur and (cur.label .. ". Click for another service; right-click to go back to your " .. ns.questErrandBack() .. ".")
    or "Repair, vendor, innkeeper, mailbox, trainers, bank and more: the arrow leads you there and back."
end

function ns.serviceDebugLines()
  local seen = 0
  for _ in pairs(seenDB()) do seen = seen + 1 end
  local cur = SF.current()
  return { "service finder: " .. #(ns.serviceNPCs or {}) .. " NPCs, " .. seen .. " learned"
    .. (cur and (", leading to " .. Q.plain(cur.place.name) .. " (" .. cur.kind .. ")") or "") }
end
