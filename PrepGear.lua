-- Dungeon Set 1 items and their Dungeon Set 2 equivalents, from tools/reference/loot.json.
-- Drop hints identify a place to farm each piece. See tools/audits/max-level-prep.md.
local _, ns = ...
local SETS = {
  WARRIOR = { name = "Battlegear of Valor",
    { 16735, 21996, "Bracers of Valor", "inv_bracer_18", "Blackrock Spire trash", true },
    { 16737, 21998, "Gauntlets of Valor", "inv_gauntlets_26", "Stratholme (Undead) - Ramstein the Gorger", true },
    { 16736, 21994, "Belt of Valor", "inv_belt_34", "Blackrock Spire or Stratholme trash", true },
    { 16734, 21995, "Boots of Valor", "inv_boots_plate_03", "Scholomance - Kirtonos the Herald" },
    { 16733, 22001, "Spaulders of Valor", "inv_shoulder_30", "Upper Blackrock Spire - Warchief Rend Blackhand" },
    { 16732, 22000, "Legplates of Valor", "inv_pants_04", "Stratholme (Undead) - Baron Rivendare" },
    { 16731, 21999, "Helm of Valor", "inv_helmet_02", "Scholomance - Darkmaster Gandling" },
    { 16730, 21997, "Breastplate of Valor", "inv_chest_plate03", "Upper Blackrock Spire - General Drakkisath" },
  },
  PALADIN = { name = "Lightforge Armor",
    { 16722, 22088, "Lightforge Bracers", "inv_bracer_14", "Scholomance - Lord Alexei Barov or trash", true },
    { 16724, 22090, "Lightforge Gauntlets", "inv_gauntlets_19", "Stratholme (Live) - Timmy the Cruel", true },
    { 16723, 22086, "Lightforge Belt", "inv_belt_11", "Stratholme trash", true },
    { 16725, 22087, "Lightforge Boots", "inv_boots_plate_03", "Stratholme (Live) - Balnazzar" },
    { 16729, 22093, "Lightforge Spaulders", "inv_shoulder_10", "Upper Blackrock Spire - The Beast" },
    { 16728, 22092, "Lightforge Legplates", "inv_pants_04", "Stratholme (Undead) - Baron Rivendare" },
    { 16727, 22091, "Lightforge Helm", "inv_helmet_08", "Scholomance - Darkmaster Gandling" },
    { 16726, 22089, "Lightforge Breastplate", "inv_chest_plate03", "Upper Blackrock Spire - General Drakkisath" },
  },
  HUNTER = { name = "Beaststalker Armor",
    { 16681, 22011, "Beaststalker's Bindings", "inv_bracer_17", "Blackrock Spire or Stratholme trash", true },
    { 16676, 22015, "Beaststalker's Gloves", "inv_gauntlets_10", "Lower Blackrock Spire - War Master Voone", true },
    { 16680, 22010, "Beaststalker's Belt", "inv_belt_28", "Blackrock Spire trash", true },
    { 16675, 22061, "Beaststalker's Boots", "inv_boots_plate_07", "Stratholme (Undead) - Nerub'enkan" },
    { 16679, 22016, "Beaststalker's Mantle", "inv_shoulder_10", "Lower Blackrock Spire - Overlord Wyrmthalak" },
    { 16678, 22017, "Beaststalker's Pants", "inv_pants_03", "Stratholme (Undead) - Baron Rivendare" },
    { 16677, 22013, "Beaststalker's Cap", "inv_helmet_24", "Scholomance - Darkmaster Gandling" },
    { 16674, 22060, "Beaststalker's Tunic", "inv_chest_chain_03", "Upper Blackrock Spire - General Drakkisath" },
  },
  ROGUE = { name = "Shadowcraft Armor",
    { 16710, 22004, "Shadowcraft Bracers", "inv_bracer_07", "Scholomance - Instructor Malicia or trash", true },
    { 16712, 22006, "Shadowcraft Gloves", "inv_gauntlets_24", "Lower Blackrock Spire - Shadow Hunter Vosh'gajin", true },
    { 16713, 22002, "Shadowcraft Belt", "inv_belt_03", "Blackrock Spire trash", true },
    { 16711, 22003, "Shadowcraft Boots", "inv_boots_08", "Scholomance - Rattlegore" },
    { 16708, 22008, "Shadowcraft Spaulders", "inv_shoulder_07", "Stratholme (Live) - Cannon Master Willey" },
    { 16709, 22007, "Shadowcraft Pants", "inv_pants_02", "Stratholme (Undead) - Baron Rivendare" },
    { 16707, 22005, "Shadowcraft Cap", "inv_helmet_41", "Scholomance - Darkmaster Gandling" },
    { 16721, 22009, "Shadowcraft Tunic", "inv_chest_leather_07", "Upper Blackrock Spire - General Drakkisath" },
  },
  PRIEST = { name = "Vestments of the Devout",
    { 16697, 22079, "Devout Bracers", "inv_belt_31", "Stratholme trash", true },
    { 16692, 22081, "Devout Gloves", "inv_gauntlets_14", "Stratholme (Live) - Archivist Galford", true },
    { 16696, 22078, "Devout Belt", "inv_belt_10", "Blackrock Spire trash", true },
    { 16691, 22084, "Devout Sandals", "inv_boots_05", "Stratholme (Undead) - Maleki the Pallid" },
    { 16695, 22082, "Devout Mantle", "inv_shoulder_02", "Upper Blackrock Spire - Solakar Flamewreath" },
    { 16694, 22085, "Devout Skirt", "inv_pants_08", "Stratholme (Undead) - Baron Rivendare" },
    { 16693, 22080, "Devout Crown", "inv_crown_01", "Scholomance - Darkmaster Gandling" },
    { 16690, 22083, "Devout Robe", "inv_chest_cloth_11", "Upper Blackrock Spire - General Drakkisath" },
  },
  SHAMAN = { name = "The Elements",
    { 16671, 22095, "Bindings of Elements", "inv_bracer_02", "Stratholme crypt trash", true },
    { 16672, 22099, "Gauntlets of Elements", "inv_gauntlets_11", "Upper Blackrock Spire - Pyroguard Emberseer", true },
    { 16673, 22098, "Cord of Elements", "inv_belt_16", "Blackrock Spire trash", true },
    { 16670, 22096, "Boots of Elements", "inv_boots_wolf", "Lower Blackrock Spire - Highlord Omokk" },
    { 16669, 22101, "Pauldrons of Elements", "inv_shoulder_29", "Upper Blackrock Spire - Gyth" },
    { 16668, 22100, "Kilt of Elements", "inv_pants_03", "Stratholme (Undead) - Baron Rivendare" },
    { 16667, 22097, "Coif of Elements", "inv_helmet_04", "Scholomance - Darkmaster Gandling" },
    { 16666, 22102, "Vest of Elements", "inv_chest_chain_11", "Upper Blackrock Spire - General Drakkisath" },
  },
  MAGE = { name = "Magister's Regalia",
    { 16683, 22063, "Magister's Bindings", "inv_jewelry_ring_23", "Blackrock Spire caster trash", true },
    { 16684, 22066, "Magister's Gloves", "inv_gauntlets_17", "Scholomance (Doctor Theolen Krastinov or trash)", true },
    { 16685, 22062, "Magister's Belt", "inv_belt_08", "Stratholme or Blackrock Spire caster trash", true },
    { 16682, 22064, "Magister's Boots", "inv_boots_02", "Stratholme (Live) - Hearthsinger Forresten" },
    { 16689, 22068, "Magister's Mantle", "inv_shoulder_23", "Scholomance - Ras Frostwhisper" },
    { 16687, 22067, "Magister's Leggings", "inv_pants_06", "Stratholme (Undead) - Baron Rivendare" },
    { 16686, 22065, "Magister's Crown", "inv_crown_02", "Scholomance - Darkmaster Gandling" },
    { 16688, 22069, "Magister's Robes", "inv_chest_cloth_25", "Upper Blackrock Spire - General Drakkisath" },
  },
  WARLOCK = { name = "Dreadmist Raiment",
    { 16703, 22071, "Dreadmist Bracers", "inv_bracer_13", "Blackrock Spire caster trash", true },
    { 16705, 22077, "Dreadmist Wraps", "inv_gauntlets_32", "Scholomance (Lorekeeper Polkelt or trash)", true },
    { 16702, 22070, "Dreadmist Belt", "inv_belt_12", "Stratholme or Scholomance caster trash", true },
    { 16704, 22076, "Dreadmist Sandals", "inv_boots_05", "Stratholme (Undead) - Baroness Anastari" },
    { 16701, 22073, "Dreadmist Mantle", "inv_misc_bone_taurenskull_01", "Scholomance - Jandice Barov" },
    { 16699, 22072, "Dreadmist Leggings", "inv_pants_08", "Stratholme (Undead) - Baron Rivendare" },
    { 16698, 22074, "Dreadmist Mask", "inv_helmet_29", "Scholomance - Darkmaster Gandling" },
    { 16700, 22075, "Dreadmist Robe", "inv_chest_cloth_49", "Upper Blackrock Spire - General Drakkisath" },
  },
  DRUID = { name = "Wildheart Raiment",
    { 16714, 22108, "Wildheart Bracers", "inv_bracer_09", "Stratholme or Scholomance trash", true },
    { 16717, 22110, "Wildheart Gloves", "inv_gauntlets_17", "Stratholme (Live) - The Unforgiven or Blackrock Spire trash", true },
    { 16716, 22106, "Wildheart Belt", "inv_belt_15", "Scholomance - The Ravenian or trash", true },
    { 16715, 22107, "Wildheart Boots", "inv_boots_08", "Lower Blackrock Spire - Mother Smolderweb" },
    { 16718, 22112, "Wildheart Spaulders", "inv_shoulder_01", "Lower Blackrock Spire - Gizrul the Slavener" },
    { 16719, 22111, "Wildheart Kilt", "inv_pants_08", "Stratholme (Undead) - Baron Rivendare" },
    { 16720, 22109, "Wildheart Cowl", "inv_helmet_27", "Scholomance - Darkmaster Gandling" },
    { 16706, 22113, "Wildheart Vest", "inv_chest_plate06", "Upper Blackrock Spire - General Drakkisath" },
  },
}

local Q, C = ns.quests, ns.C

local function have(id)
  local count = Q.try(C_Item and C_Item.GetItemCount, id, true)
  if type(count) ~= "number" then count = Q.try(GetItemCount, id, true) end
  return type(count) == "number" and count > 0
end

function ns.prepGear()
  local _, class = UnitClass("player")
  local set = SETS[class]
  if not set then return end
  local equipped = {}
  for _, slot in ipairs({ 1, 3, 5, 6, 7, 8, 9, 10 }) do
    local id = Q.try(GetInventoryItemID, "player", slot)
    if not id then
      local link = Q.try(GetInventoryItemLink, "player", slot)
      id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
    end
    if id then equipped[id] = true end
  end
  local status, count, upgrades = {}, 0, 0
  for i, row in ipairs(set) do
    local item, upgrade = row[1], row[2]
    if equipped[upgrade] or have(upgrade) then
      status[i] = "Upgraded"
      upgrades = upgrades + 1
    elseif equipped[item] or have(item) then status[i] = "Collected" end
    if status[i] then count = count + 1 end
  end
  return { set = set, status = status, count = count, upgrades = upgrades }
end

local function gearCard(U, x, y, w, row, status)
  local upgraded = status == "Upgraded"
  local id, name, icon, source, tradable = upgraded and row[2] or row[1], row[3], row[4], row[5], row[6]
  local hint = source .. (tradable and " or Auction House" or "")
  local tone = status and C.green or C.gold
  U.icon(icon, x + 9, y + 10, 31):EnableMouse(false)
  local h = U.T(name, x + 49, y + 8, w - 59, "body", C.light)
  local cursor = y + 10 + h
  cursor = cursor + U.T(status or "Missing", x + 49, cursor, w - 59, "small", tone) + 3
  local bottom = math.max(y + 67, cursor + U.T(hint, x + 49, cursor, w - 59, "small", C.dim) + 9)
  U.box(x, y, w, bottom - y, C.panel, status and C.edge or C.edgeSoft)
  if status then U.rect(x + 1, y + 6, 3, bottom - y - 12, C.green, "border", 2) end

  local function itemTooltip(owner)
    local tip = GameTooltip
    if not tip then return end
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    if type(tip.SetHyperlink) ~= "function" or not pcall(tip.SetHyperlink, tip, "item:" .. id) then
      tip:SetText(upgraded and ("Dungeon Set 2 upgrade for " .. name) or name)
    end
    tip:AddLine(upgraded and ("Base piece source - " .. hint) or hint, 0.85, 0.82, 0.65, true)
    tip:Show()
  end
  local hit = U.hit(x, y, w, bottom - y, name, hint, itemTooltip, name)
  hit:SetScript("OnEnter", itemTooltip)
  return bottom
end

function ns.drawPrepGear(U, x, y, w, gear)
  local top, total = y, #gear.set
  local status = gear.count .. "/" .. total .. " collected"
  local tone = gear.count == total and C.green or C.accent
  local h = U.T(gear.set.name, x + 12, y + 9, w - 134, "head", C.light)
  U.T(status, x + w - 111, y + 13, 99, "small", tone, "RIGHT")
  y = math.max(y + 38, y + h + 15)
  if gear.upgrades > 0 then
    y = y + U.T(gear.upgrades .. "/" .. total .. " upgraded to Dungeon Set 2", x + 12, y - 2, w - 24, "small", C.dim) + 5
  end
  local gap = 4
  local segment = math.floor((w - 24 - (total - 1) * gap) / total)
  for i = 1, total do
    U.rect(x + 12 + (i - 1) * (segment + gap), y, segment, 5,
      gear.status[i] and tone or C.edgeSoft, "border", 2)
  end
  U.box(x, top, w, y - top + 15, C.panel, C.edge)
  y = y + 23

  local columns = w >= 420 and 2 or 1
  local each = math.floor((w - 8 * (columns - 1)) / columns)
  local bottom = y
  for i, row in ipairs(gear.set) do
    local column = (i - 1) % columns
    bottom = math.max(bottom, gearCard(U, x + column * (each + 8), y, each, row, gear.status[i]))
    if column == columns - 1 or i == total then y = bottom + 8 end
  end
  return y + 4
end
