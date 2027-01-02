-- Headless mock of the WoW: Forever API surface the addon uses.
-- Loaded into a fresh Lua 5.1 state (lupa) per test run; tests/run.py drives it.
--
-- MOCK.setup{ class = "WARRIOR", minimal = false } must be called before loading the addon.
-- minimal = true removes every API the addon should treat as optional, to prove the guards work.

MOCK = {
  time = 0,
  level = 1,
  combat = false,
  cursor = { 0, 0 },
  problems = {},      -- non-fatal findings (non-ASCII text, bad macros, ...)
  chat = {},          -- every chat line
  frames = {},        -- every frame, creation order (for EnumerateFrames)
  updaters = {},      -- frames with an OnUpdate script
  timers = {},
  anims = {},         -- playing animation groups
  events = {},        -- event -> list of frames
  macros = {},        -- { name, icon, body, perChar }
  spells = {},        -- spellID -> name (C_Spell.GetSpellName)
  fileIDs = {},       -- lower(path) -> id
  nextFileID = 500000,
  missingTextures = {},
  disabledTemplates = {},
  atlases = {},       -- atlas names the client knows (C_Texture.GetAtlasInfo / SetAtlas)
  unspent = nil,      -- talent points to spend; nil = one per level from 10 (the usual case)
  mouseOver = {},
  textures = 0,
}

local function problem(kind, msg)
  MOCK.problems[#MOCK.problems + 1] = kind .. ": " .. msg
end
MOCK.problem = problem

local function ascii(s, where)
  if not MOCK.locale and type(s) == "string" and s:find("[\128-\255]") then
    problem("non-ascii", where .. ": " .. s:sub(1, 80))
  end
end
MOCK.ascii = ascii

-- Events that exist in the client. Anything else throws on RegisterEvent, like Forever.
MOCK.knownEvents = {
  PLAYER_LOGIN = true, PLAYER_LOGOUT = true, PLAYER_ENTERING_WORLD = true, PLAYER_LEAVING_WORLD = true, PLAYER_LEVEL_UP = true,
  PLAYER_REGEN_ENABLED = true, PLAYER_REGEN_DISABLED = true, CVAR_UPDATE = true, ADDON_LOADED = true, VARIABLES_LOADED = true,
  -- optional: the minimal client doesn't know these (MOCK.setup removes them)
  PLAYER_ALIVE = true, PLAYER_UNGHOST = true, MINIMAP_UPDATE_TRACKING = true, LEARNED_SPELL_IN_TAB = true, LEARNED_SPELL_IN_SKILL_LINE = true,
  SPELLS_CHANGED = true, SKILL_LINES_CHANGED = true, CHAT_MSG_SKILL = true, TRADE_SKILL_SHOW = true,
  TRADE_SKILL_UPDATE = true, TRADE_SKILL_CLOSE = true, TRAINER_SHOW = true, TRAINER_CLOSED = true, TRAINER_UPDATE = true,
  GAME_PAD_ACTIVE_CHANGED = true, ITEM_TEXT_READY = true, ZONE_CHANGED = true, ZONE_CHANGED_INDOORS = true,
}
MOCK.optionalEvents = { "ITEM_TEXT_READY", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "GAME_PAD_ACTIVE_CHANGED", "PLAYER_ALIVE", "PLAYER_UNGHOST", "MINIMAP_UPDATE_TRACKING", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "SPELLS_CHANGED",
  "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL", "TRADE_SKILL_SHOW", "TRADE_SKILL_UPDATE", "TRADE_SKILL_CLOSE", "TRAINER_SHOW",
  "TRAINER_CLOSED", "TRAINER_UPDATE" }
for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE",
  "QUEST_QUERY_COMPLETE", "PLAYER_CONTROL_GAINED", "NEW_TAXI_PATH",
  "ZONE_CHANGED_NEW_AREA", "TAXIMAP_OPENED", "QUEST_DETAIL", "QUEST_COMPLETE", "HEARTHSTONE_BOUND",
  "GOSSIP_SHOW", "QUEST_GREETING", "BAG_UPDATE_DELAYED", "CONFIRM_BINDER", "PLAYER_XP_UPDATE",
  "CHAT_MSG_COMBAT_XP_GAIN", "QUEST_FINISHED", "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PLAYER_DEAD",
  "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL", "COMBAT_LOG_EVENT_UNFILTERED", "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED",
  "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE", "PLAYER_MONEY", "LOOT_OPENED", "LOOT_CLOSED",
  "TIME_PLAYED_MSG", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TARGET_CHANGED", "TRAIT_CONFIG_UPDATED", "CHARACTER_POINTS_CHANGED",
  "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT",
  "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "REPLICATE_ITEM_LIST_UPDATE", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
  "COMMODITY_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_UPDATED", "ITEM_SEARCH_RESULTS_ADDED", "COMMODITY_PRICE_UPDATED", "COMMODITY_PRICE_UNAVAILABLE",
  "COMMODITY_PURCHASE_SUCCEEDED", "COMMODITY_PURCHASE_FAILED", "AUCTION_HOUSE_AUCTION_CREATED", "OWNED_AUCTIONS_UPDATED",
  "AUCTION_CANCELED", "AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_THROTTLED_SYSTEM_READY", "AUCTION_HOUSE_BROWSE_FAILURE", "UNIT_HEALTH",
  "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT", "CHAT_MSG_TEXT_EMOTE", "CHAT_MSG_COMBAT_HONOR_GAIN", "RESURRECT_REQUEST", "TRADE_SHOW",
  "UI_INFO_MESSAGE", "PLAYER_GUILD_UPDATE", "UPDATE_BATTLEFIELD_SCORE", "MAIL_SHOW", "MAIL_CLOSED", "MAIL_INBOX_UPDATE", "MAIL_SEND_SUCCESS", "MAIL_FAILED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "UI_ERROR_MESSAGE",
  "AUCTION_HOUSE_PURCHASE_COMPLETED", "PLAYER_UPDATE_RESTING", "PLAYER_MOUNT_DISPLAY_CHANGED", "NAME_PLATE_UNIT_ADDED",
  "UPDATE_MOUSEOVER_UNIT", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "TRADE_ACCEPT_UPDATE", "TRADE_CLOSED",
  "PARTY_INVITE_REQUEST", "PLAYER_FLAGS_CHANGED", "EQUIP_BIND_CONFIRM", "UPDATE_FACTION", "PLAYER_SOFT_INTERACT_CHANGED",
  "NAME_PLATE_UNIT_REMOVED", "GROUP_ROLES_CHANGED", "PLAYER_ROLES_ASSIGNED", "UPDATE_INVENTORY_DURABILITY", "MIRROR_TIMER_START", "MIRROR_TIMER_STOP",
  "UPDATE_SHAPESHIFT_FORM", "UPDATE_BONUS_ACTIONBAR" }) do
  MOCK.knownEvents[event] = true
  table.insert(MOCK.optionalEvents, event)
end

MOCK.questLog, MOCK.questDone = {}, {}
-- Reputation: MOCK.factions[id] = { name, standing (1-8), value (into the standing) }.
MOCK.factions = {}
local STANDING_BASE = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
local STANDING_SIZE = { 36000, 3000, 3000, 3000, 6000, 12000, 21000, 1000 }
function GetFactionInfoByID(id)
  local f = MOCK.factions[id]
  if not f then return nil end
  local base = STANDING_BASE[f.standing]
  return f.name, "", f.standing, base, base + STANDING_SIZE[f.standing], base + (f.value or 0)
end
function MOCK.setStanding(id, name, standing, value)
  MOCK.factions[id] = { name = name, standing = standing, value = value or 0 }
  MOCK.event("UPDATE_FACTION")
end
MOCK.questMap, MOCK.questX, MOCK.questY, MOCK.facing = 1429, 48, 43, 0
C_QuestLog = {
  GetNumQuestLogEntries = function() return #MOCK.questLog end,
  GetInfo = function(i) return MOCK.questLog[i] end,
  GetQuestObjectives = function(id)
    for _, q in ipairs(MOCK.questLog) do if q.questID == id then return q.objectives end end
  end,
  IsQuestFlaggedCompleted = function(id) return MOCK.questDone[id] or false end,
  -- Abandoning: the selected quest goes when AbandonQuest runs after SetAbandonQuest (MOCK.abandoned).
  SetSelectedQuest = function(id) MOCK.selectedQuest = id end,
  SetAbandonQuest = function() MOCK.abandoning = MOCK.selectedQuest end,
  AbandonQuest = function()
    MOCK.abandoned, MOCK.abandoning = MOCK.abandoning, nil
    MOCK.abandonedAll = MOCK.abandonedAll or {}
    MOCK.abandonedAll[#MOCK.abandonedAll + 1] = MOCK.abandoned
  end,
  -- The objective tracker: MOCK.watches[questID] = true while watched.
  AddQuestWatch = function(id) MOCK.watches = MOCK.watches or {}; MOCK.watches[id] = true end,
  RemoveQuestWatch = function(id) if MOCK.watches then MOCK.watches[id] = nil end end,
  GetQuestWatchType = function(id) return MOCK.watches and MOCK.watches[id] and 0 or nil end,
  -- MOCK.notPushable[questID]: the game won't let that quest be shared
  IsPushableQuest = function(id) return not (MOCK.notPushable and MOCK.notPushable[id]) end,
}
-- Parties: MOCK.party = in a party (MOCK.raid = a raid); addon messages go to MOCK.addonSent, chat to MOCK.said,
-- QuestLogPushQuest shares MOCK.selectedQuest (MOCK.pushed). MOCK.partyMembers = { { name, realm, level,
-- class, offline, dead, leader } } are party1..N (UnitName/UnitLevel/UnitClass/UnitIsConnected/UnitIsDeadOrGhost,
-- GetNumSubgroupMembers).
function IsInGroup() return MOCK.party or false end
function IsInRaid() return MOCK.party and MOCK.raid or false end
local function partyMember(unit)
  local n = type(unit) == "string" and tonumber(unit:match("^party(%d)$"))
  return n and MOCK.party and MOCK.partyMembers and MOCK.partyMembers[n] or nil
end
MOCK.partyMember = partyMember
function GetNumSubgroupMembers() return MOCK.party and MOCK.partyMembers and #MOCK.partyMembers or 0 end
-- MOCK.partyMembers[n].leader = that member leads the party (MOCK.leader = you do).
function UnitIsGroupLeader(unit)
  local m = partyMember(unit)
  if m then return m.leader == true end
  return unit == "player" and MOCK.leader == true
end
function UnitIsConnected(unit)
  local m = partyMember(unit)
  if m then return not m.offline end
  return true
end
C_ChatInfo = {
  RegisterAddonMessagePrefix = function(prefix) MOCK.addonPrefixes = MOCK.addonPrefixes or {}; MOCK.addonPrefixes[prefix] = true; return true end,
  SendAddonMessage = function(prefix, text, channel, target)
    if #text > 255 then error("SendAddonMessage: over 255 bytes", 2) end
    MOCK.addonSent = MOCK.addonSent or {}
    table.insert(MOCK.addonSent, { prefix = prefix, text = text, channel = channel, target = target })
  end,
}
-- Custom chat channels: MOCK.channels[name] = number once joined (JoinTemporaryChannel), MOCK.channelRefused stops joins.
MOCK.channels = {}
function JoinTemporaryChannel(name)
  if MOCK.channelRefused then return end
  if not MOCK.channels[name] then
    local n = 4
    for _, v in pairs(MOCK.channels) do n = math.max(n, v) end
    MOCK.channels[name] = n + 1
  end
  return 1, name
end
function GetChannelName(name) local id = MOCK.channels[name]; if id then return id, name end return 0 end
function LeaveChannelByName(name) MOCK.channels[name] = nil end
function SendChatMessage(text, channel)
  if #text > 255 then error("SendChatMessage: over 255 bytes", 2) end
  MOCK.said = MOCK.said or {}
  table.insert(MOCK.said, { text = text, channel = channel })
end
function GetQuestLink(id) return MOCK.questLinks and MOCK.questLinks[id] end
-- The game's link handling (the Item Book's shift-click): MOCK.insertedLinks; gone in the minimal client.
-- Like the client it inserts only into a chat box the player opened (MOCK.chatOpen) and says false
-- otherwise; ChatEdit_GetActiveWindow returns that box.
function ChatEdit_GetActiveWindow() return MOCK.chatOpen and { Insert = function() end } or nil end
function ChatEdit_InsertLink(text)
  if not MOCK.chatOpen then return false end
  MOCK.insertedLinks = MOCK.insertedLinks or {}; table.insert(MOCK.insertedLinks, text); return true
end
function ChatFrameAddMessageEventFilter(event, filter)
  MOCK.chatFilters = MOCK.chatFilters or {}
  MOCK.chatFilters[event] = filter
end
-- protected in Forever: only from a click (a timer or an addon message got "the game blocked the Codex")
function QuestLogPushQuest()
  if not MOCK.inClick then problem("hardware", "QuestLogPushQuest outside a click"); error("QuestLogPushQuest: blocked", 2) end
  MOCK.pushed = MOCK.selectedQuest
end
-- Forever can block the map's controller focus change when an addon opens it.
function OpenWorldMap(map)
  MOCK.openedMap = map
  if MOCK.blockControllerMap and (MOCK.gamepadUI or MOCK.gamepad) then
    MOCK.event("ADDON_ACTION_BLOCKED", "LevelingCodex", "SetPreferredGamepadInteractTarget()")
  end
end
C_Map = {
  GetBestMapForUnit = function() return MOCK.questMap end,
  GetMapArtLayers = function(id)
    local art = MOCK.mapArt and MOCK.mapArt[id]
    return art and art.layers
  end,
  GetMapArtLayerTextures = function(id, layer)
    local art = MOCK.mapArt and MOCK.mapArt[id]
    return art and art.textures[layer]
  end,
  -- MOCK.mapInfo[id] = { name, mapType, parentMapID } (opt-in: other names change "Travel to" captions)
  GetMapInfo = function(id)
    local m = MOCK.mapInfo and MOCK.mapInfo[id]
    if m then return m end
    return id == 1433 and { name = "Redridge Mountains" } or nil
  end,
  GetMapWorldSize = function(id)
    local size = MOCK.mapSizes and MOCK.mapSizes[id]
    if size then return size[1], size[2] end
  end,
  GetPlayerMapPosition = function()
    return { GetXY = function() return MOCK.questX / 100, MOCK.questY / 100 end }
  end,
  -- The map waypoint: MOCK.userWaypoint = { uiMapID, position = { x, y } } (0-1), MOCK.noWaypointMaps[map].
  SetUserWaypoint = function(point) MOCK.userWaypoint = point end,
  GetUserWaypoint = function() return MOCK.userWaypoint end,
  ClearUserWaypoint = function() MOCK.userWaypoint = nil end,
  CanSetUserWaypointOnMap = function(map) return not (MOCK.noWaypointMaps and MOCK.noWaypointMaps[map]) end,
}
C_MapExplorationInfo = {
  GetExploredMapTextures = function(id)
    return MOCK.mapOverlays and MOCK.mapOverlays[id]
  end,
}
C_SuperTrack = { SetSuperTrackedUserWaypoint = function(on) MOCK.superTracked = on end,
  IsSuperTrackingUserWaypoint = function() return MOCK.superTracked and true or false end }
function GetPlayerFacing() return MOCK.facing end
function GetBindLocation() return MOCK.bind end
function IsMounted() return MOCK.mounted == true end
function IsResting() return MOCK.resting == true end
function GetSubZoneText() return MOCK.subZone or "" end
function IsFalling() return MOCK.falling == true end -- MOCK.falling: you are in the air (gone in the minimal client)
function GetRealZoneText() return MOCK.zoneText end
function GetInstanceInfo()
  return MOCK.instanceName, MOCK.instanceName and (MOCK.instanceType or "party") or "none", nil, nil, nil, nil, nil, MOCK.instanceID
end
-- Raid lockouts: MOCK.savedInstances = { { name, id, down = { ["Boss"] = true }, bosses = { "Boss", ... } } }.
function GetNumSavedInstances() return MOCK.savedInstances and #MOCK.savedInstances or 0 end
function GetSavedInstanceInfo(i)
  local lock = MOCK.savedInstances[i]
  return lock.name, lock.id, 1000, 3, true, false, 0, true, 10, "10 Player", #lock.bosses, 1
end
function GetSavedInstanceEncounterInfo(i, n)
  local lock = MOCK.savedInstances[i]
  return lock.bosses[n], nil, lock.down[lock.bosses[n]] == true
end
function UnitOnTaxi() return MOCK.onTaxi or false end
-- XP: MOCK.xp / MOCK.xpMax / MOCK.rested; MOCK.rewardXP[questID] for GetQuestLogRewardXP.
function UnitXP() return MOCK.xp or 0 end
function UnitXPMax() return MOCK.xpMax or 0 end
function GetXPExhaustion() return MOCK.rested end
function GetQuestLogRewardXP(id) return MOCK.rewardXP and MOCK.rewardXP[id] or 0 end
-- MOCK.rewardMoney[questID]; a second return value like the client's, so tonumber(f()) breaks here too
function GetQuestLogRewardMoney(id) return MOCK.rewardMoney and MOCK.rewardMoney[id] or 0, 0 end
-- Death: MOCK.ghost = released, MOCK.corpse = { map, x, y } (percent) for C_DeathInfo.
function UnitIsGhost() return MOCK.ghost or false end
C_DeathInfo = {
  GetCorpseMapPosition = function(map)
    local c = MOCK.corpse
    if c and c[1] == map then return { GetXY = function() return c[2] / 100, c[3] / 100 end } end
  end,
}
function NumTaxiNodes() return #(MOCK.taxiNodes or {}) end
function TaxiNodeName(i) return MOCK.taxiNodes[i][1] end
function TaxiNodeGetType(i) return MOCK.taxiNodes[i][2] end
function TakeTaxiNode(i) MOCK.tookTaxi = i end
function TaxiNodeOnButtonEnter(button) MOCK.taxiHovered = button end
-- Blizzard's popups belong to the Blizzard UI. Confirming an NPC interaction from addon code is
-- blocked (Forever's ADDON_ACTION_FORBIDDEN dialog), and StaticPopup_Hide from addon code taints the
-- popup system, so the next protected popup button (the Spirit Healer's Accept) is blocked and
-- blamed on the addon. Every call here comes from the addon, so each one is a problem.
local function blizzardOnly(name)
  return function(which)
    MOCK.forbidden = name
    problem("forbidden", name .. "(" .. tostring(which) .. ") from addon code: only the Blizzard UI may call it")
  end
end
-- Opening or focusing a chat box from add-on code runs the controller's focus code tainted
-- (SetGamepadFocus -> SetFallThroughCatcherActive): Forever then blocks
-- SetPreferredGamepadInteractTarget and blames the add-on (the Item Book's Link in chat, 2026-12-08).
ChatFrame_OpenChat = blizzardOnly("ChatFrame_OpenChat")
ChatEdit_ActivateChat = blizzardOnly("ChatEdit_ActivateChat")
-- Secret values (Forever hides some numbers from addon code, e.g. your speed in flight): MOCK.SECRET
-- stands for one. Arithmetic on it fails like the client's "numeric conversion on a secret value".
MOCK.SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
function issecretvalue(v) return v == MOCK.SECRET end
local rawTonumber = tonumber
function tonumber(v, ...)
  if v == MOCK.SECRET then error("attempt to perform numeric conversion on a secret number value", 2) end
  return rawTonumber(v, ...)
end
-- GetUnitSpeed: current, run, flight, swim (MOCK.runSpeed, default 7).
function GetUnitSpeed(unit)
  local run = MOCK.runSpeed or 7
  return run == MOCK.SECRET and run or 0, run, run, run
end
-- The client's call stack (WoW's debugstack: start 1 = the function that calls it, then the top
-- `top` levels; Lua's own traceback drops the middle of deep stacks).
function debugstack(start, top)
  local lines, level = {}, (start or 1) + 1
  while #lines < (top or 12) do
    local info = debug.getinfo(level, "Sln")
    if not info then break end
    if info.what == "C" then
      lines[#lines + 1] = "[C]: in function '" .. tostring(info.name or "?") .. "'"
    else
      local src = info.source:sub(1, 1) == "@" and info.source:sub(2) or info.short_src
      lines[#lines + 1] = src .. ":" .. tostring(info.currentline) .. ": in function " .. tostring(info.name or "?")
    end
    level = level + 1
  end
  return table.concat(lines, "\n")
end
ConfirmBinder = blizzardOnly("ConfirmBinder")
StaticPopup_Hide = blizzardOnly("StaticPopup_Hide")
C_PlayerInteractionManager = {
  ConfirmationInteraction = blizzardOnly("C_PlayerInteractionManager.ConfirmationInteraction"),
  ClearInteraction = blizzardOnly("C_PlayerInteractionManager.ClearInteraction"),
}
Enum = { PlayerInteractionType = { Binder = 5, SpiritHealer = 7 } }
-- Quest log usable items, by log index: MOCK.questItems[i] = { link, icon }.
MOCK.questItems = {}
function GetQuestLogSpecialItemInfo(i)
  local q = MOCK.questItems[i]
  if q then return q[1], q[2], 1, true end
end
function GetItemIcon(item) return "Interface\\Icons\\INV_Misc_QuestionMark" end
-- Gossip list (C_GossipInfo) and the greeting window; selections are recorded.
MOCK.gossipAvailable, MOCK.gossipActive, MOCK.greetingAvailable = {}, {}, {}
C_GossipInfo = {
  GetAvailableQuests = function() return MOCK.gossipAvailable end,
  GetActiveQuests = function() return MOCK.gossipActive end,
  SelectAvailableQuest = function(id) MOCK.gossipPicked = id end,
  SelectActiveQuest = function(id) MOCK.gossipPicked = id end,
  -- MOCK.gossipOptions = { { gossipOptionID, name, icon } }; SelectOption records MOCK.gossipOption.
  GetOptions = function() return MOCK.gossipOptions or {} end,
  SelectOption = function(id) MOCK.gossipOption = id end,
}
function GetNumAvailableQuests() return #MOCK.greetingAvailable end
function GetAvailableTitle(i) return MOCK.greetingAvailable[i] and MOCK.greetingAvailable[i].title end
function GetAvailableQuestInfo(i)
  local q = MOCK.greetingAvailable[i]
  if q then return false, 0, false, false, q.questID end
end
function SelectAvailableQuest(i) MOCK.greetingPicked = i end
function IsAltKeyDown() return MOCK.alt or false end
function GetQuestID() return MOCK.interactionQuest end
function GetNumQuestChoices() return MOCK.questChoices or 0 end
function AcceptQuest() MOCK.questAccepted = MOCK.interactionQuest end
function GetQuestReward() MOCK.questRewarded = MOCK.interactionQuest end
-- Reward choices: MOCK.rewardChoices[i] = { name, count, sellPrice (nil = not cached yet) }.
function GetQuestItemInfo(kind, i)
  local r = kind == "choice" and MOCK.rewardChoices and MOCK.rewardChoices[i]
  if r then return r[1], 134400, r[2] or 1, 2, true end
end
function GetQuestItemLink(kind, i)
  local r = kind == "choice" and MOCK.rewardChoices and MOCK.rewardChoices[i]
  if r then return "|cff1eff00|Hitem:" .. (70000 + i) .. "::::::::|h[" .. r[1] .. "]|h|r" end
end

----------------------------------------------------------------------------
-- Widgets
----------------------------------------------------------------------------

local Region, Texture, FontString, Frame, Button, ScrollFrame, EditBox, Slider = {}, {}, {}, {}, {}, {}, {}, {}
local AnimGroup, Anim = {}, {}

local function inherit(child, parent)
  for k, v in pairs(parent) do if child[k] == nil then child[k] = v end end
end

local function new(class, otype, parent, name)
  local o = setmetatable({ _type = otype, _parent = parent, _shown = true, _points = {}, _w = 0, _h = 0,
    _alpha = 1, _scale = 1, _name = name, _scripts = {}, _children = {}, _regions = {} }, { __index = class })
  return o
end

-- Region (shared by frames and textures/fontstrings)
function Region:GetObjectType() return self._type end
function Region:IsObjectType(t) return self._type == t or (t == "Frame" and self._isFrame) or (t == "Region") end
function Region:GetName() return self._name end
function Region:GetParent() return self._parent end
-- Secure frames (SecureActionButtonTemplate) refuse changes in combat, like the client.
local function secureCheck(self, what)
  if self._secure and MOCK.combat then error("ADDON_ACTION_BLOCKED: " .. what .. " on a secure frame in combat", 3) end
end
function Region:SetPoint(point, rel, relPoint, x, y)
  secureCheck(self, "SetPoint")
  if type(rel) == "number" then rel, relPoint, x, y = nil, point, rel, relPoint end
  if type(rel) == "string" then rel = _G[rel] end
  if rel == self then error("Cannot anchor to itself", 2) end
  -- anchoring to a frame anchored to us would be a loop
  if type(rel) == "table" and rel._points then
    for _, p in ipairs(rel._points) do
      if p[2] == self then error("Cannot anchor to a region dependent on it", 2) end
    end
  end
  if relPoint == nil then relPoint = point end
  for i, p in ipairs(self._points) do
    if p[1] == point then table.remove(self._points, i); break end
  end
  self._points[#self._points + 1] = { point, rel or self._parent, relPoint, x or 0, y or 0 }
  self._pointSets = (self._pointSets or 0) + 1 -- lets tests see whether something was moved
end
function Region:SetAllPoints(rel) self:ClearAllPoints(); self:SetPoint("TOPLEFT", rel or self._parent); self:SetPoint("BOTTOMRIGHT", rel or self._parent) end
function Region:ClearAllPoints() self._points = {} end
function Region:GetNumPoints() return #self._points end
function Region:GetPoint(i)
  local p = self._points[i or 1]
  if p then return p[1], p[2], p[3], p[4], p[5] end
end
function Region:SetSize(w, h) self._w, self._h = w, h end
function Region:SetWidth(w) self._w = w end
function Region:SetHeight(h) self._h = h end
function Region:GetWidth() return self._w end
function Region:GetHeight() return self._h end
function Region:GetSize() return self._w, self._h end
function Region:GetCenter()
  -- a frame placed by its centre from the screen's bottom left is where it says (its own units)
  local p = self._points[1]
  if p and p[1] == "CENTER" and p[2] == UIParent and p[3] == "BOTTOMLEFT" then return p[4], p[5] end
  return self._cx or 500, self._cy or 500
end
function Region:GetLeft() return self._left or 0 end
function Region:GetRight() return self._right or ((self._left or 0) + (self._w or 0)) end
function Region:GetTop() return self._top or 700 end
function Region:GetBottom() return self._bottom or 100 end
function Region:IsShown() return self._shown end
function Region:IsVisible()
  local f = self
  while f do
    if not f._shown then return false end
    f = f._parent
  end
  return true
end
local function fire(self, script, ...)
  local fn = self._scripts[script]
  if fn then return fn(self, ...) end
end
MOCK.fire = fire
-- Like the client: a frame that becomes visible or invisible fires OnShow/OnHide, and so does
-- every shown child under it (hiding UIParent for a cinematic or Alt+Z reaches the addon's frames).
local function fireTree(self, script)
  fire(self, script)
  for _, child in ipairs(self._children or {}) do
    if child._shown then fireTree(child, script) end
  end
end
function Region:Show()
  secureCheck(self, "Show")
  if self._shown then return end
  self._shown = true
  if self:IsVisible() then fireTree(self, "OnShow") end
end
function Region:Hide()
  secureCheck(self, "Hide")
  if not self._shown then return end
  local wasVisible = self:IsVisible()
  self._shown = false
  if wasVisible then fireTree(self, "OnHide") end
end
function Region:SetShown(on) if on then self:Show() else self:Hide() end end
function Region:SetAlpha(a) self._alpha = a end
function Region:GetAlpha() return self._alpha end
function Region:SetScale(s) self._scale = s end
function Region:GetScale() return self._scale end
function Region:GetEffectiveScale() return self._scale end
function Region:CreateAnimationGroup()
  local g = setmetatable({ _owner = self, _anims = {}, _scripts = {}, _playing = false, _elapsed = 0 }, { __index = AnimGroup })
  return g
end
function Region:SetParent(p)
  self._parent = p
end
function Region:SetIgnoreParentAlpha() end
function Region:SetIgnoreParentScale() end

-- Texture
inherit(Texture, Region)
function Texture:SetTexture(path)
  if path == nil then self._tex = nil; return true end
  if type(path) == "string" then
    if path == "" then problem("texture", "empty path"); return false end
    if MOCK.missingTextures[path:lower()] then return false end
    self._tex = GetFileIDFromPath and GetFileIDFromPath(path) or MOCK.fileID(path)
    self._path = path
    return true
  end
  self._tex = path
  return true
end
function Texture:GetTexture() return self._tex end
function Texture:SetAtlas(name)
  if not (MOCK.atlases[name]) then error("SetAtlas: unknown atlas " .. tostring(name), 2) end
  self._atlas, self._tex = name, "atlas:" .. name
  return true
end
function Texture:GetAtlas() return self._atlas end
function Texture:SetTexCoord(...)
  -- like the client: a masked texture refuses texture coordinates
  if self._masked then error("Texture:SetTexCoord(): Cannot set tex coords when texture has mask.", 2) end
  self._coords = { ... }
end
function Texture:SetMask(file) self._masked = file and true or nil end
function Texture:GetTexCoord()
  local c = self._coords or { 0, 1, 0, 1 }
  if #c == 4 then return c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4] end
  return unpack(c)
end
function Texture:SetColorTexture(r, g, b, a)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then error("SetColorTexture: bad color", 2) end
  self._tex = "color"
  self._color = { r, g, b, a or 1 }
  -- like the client: a gradient or rotation from an earlier use survives a new colour
  if self._grad then self._gradStale = true end
  if self._rot and self._rot ~= 0 then self._rotStale = true end
end
function Texture:SetVertexColor(r, g, b, a) self._vertex = { r or 1, g or 1, b or 1, a or 1 } end
function Texture:GetVertexColor()
  local v = self._vertex or { 1, 1, 1, 1 }
  return v[1], v[2], v[3], v[4]
end
function Texture:SetBlendMode(m) if m ~= "ADD" and m ~= "BLEND" and m ~= "ALPHAKEY" and m ~= "DISABLE" and m ~= "MOD" then error("bad blend mode", 2) end end
function Texture:SetDrawLayer(layer, sub)
  if sub and (sub < -8 or sub > 7) then error("SetDrawLayer: sublevel out of range", 2) end
  self._layer = layer
end
function Texture:SetHorizTile() end
function Texture:SetVertTile() end
function Texture:SetDesaturated(on) self._desat = on and true or false end
function Texture:SetRotation(r) self._rot, self._rotStale = r, false end
function Texture:SetGradient(orient, c1, c2)
  if type(c1) ~= "table" or type(c2) ~= "table" then error("SetGradient expects colors", 2) end
  self._grad, self._gradStale = true, false
end

-- FontString
inherit(FontString, Region)
function FontString:SetText(s)
  if s ~= nil and type(s) ~= "string" and type(s) ~= "number" then error("SetText: bad type " .. type(s), 2) end
  s = s and tostring(s) or nil
  ascii(s, "FontString:SetText")
  self._text = s
end
function FontString:SetFormattedText(fmt, ...) self:SetText(string.format(fmt, ...)) end
function FontString:GetText() return self._text end
function FontString:SetFont(path, size, flags)
  if type(path) ~= "string" or type(size) ~= "number" then error("SetFont: bad args", 2) end
  if MOCK.badFonts and MOCK.badFonts[path] == "refused" then return false end
  self._font, self._fontStale = path, false
  return true
end
function FontString:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
-- like the client: a font set with SetFont sticks; SetFontObject alone doesn't replace it
function FontString:SetFontObject(o)
  if self._font then self._fontStale = true end
end
function FontString:SetTextColor(r, g, b, a)
  if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then error("SetTextColor: bad color", 2) end
  self._color = { r, g, b, a or 1 }
end
function FontString:GetTextColor()
  local c = self._color or { 1, 1, 1, 1 }
  return c[1], c[2], c[3], c[4]
end
function FontString:SetShadowColor() end
function FontString:SetShadowOffset() end
function FontString:SetSpacing() end
function FontString:SetWordWrap(on) self._wrap = on end
function FontString:SetNonSpaceWrap() end
function FontString:SetMaxLines() end
function FontString:SetJustifyH(j) if j ~= "LEFT" and j ~= "RIGHT" and j ~= "CENTER" then error("SetJustifyH: " .. tostring(j), 2) end end
function FontString:SetJustifyV() end
-- MOCK.badFonts[path] = "refused" (SetFont returns false) or "blank" (loads, but measures and draws nothing)
function FontString:GetStringWidth()
  if MOCK.badFonts and MOCK.badFonts[self._font] then return 0 end
  return #(self._text or "") * 6
end
function FontString:GetStringHeight()
  local t = self._text or ""
  if t == "" then return 0 end
  local w = self._w > 0 and self._w or 10000
  local lines = 0
  for line in (t .. "\n"):gmatch("(.-)\n") do lines = lines + math.max(1, math.ceil(#line * 6 / w)) end
  return lines * 14
end

-- Frame
inherit(Frame, Region)
function Frame:CreateTexture(name, layer, template, sub)
  local t = new(Texture, "Texture", self, name)
  self._regions[#self._regions + 1] = t
  if name then _G[name] = t end
  MOCK.textures = MOCK.textures + 1
  return t
end
-- Lines (the auction charts): a texture with two end points; gone in the minimal client.
function Frame:CreateLine(name, layer)
  local l = self:CreateTexture(name, layer)
  l._isLine = true
  return l
end
function Texture:SetStartPoint(point, rel, x, y)
  if not self._isLine then error("SetStartPoint: not a line", 2) end
  if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetStartPoint: bad args", 2) end
  self._start = { point, rel, x, y }
end
function Texture:SetEndPoint(point, rel, x, y)
  if not self._isLine then error("SetEndPoint: not a line", 2) end
  if type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then error("SetEndPoint: bad args", 2) end
  self._finish = { point, rel, x, y }
end
function Texture:SetThickness(n)
  if not self._isLine or type(n) ~= "number" then error("SetThickness: bad args", 2) end
  self._thick = n
end
function Frame:SetClipsChildren(on) self._clips = on and true or false end
function Frame:CreateFontString(name, layer, template)
  local fs = new(FontString, "FontString", self, name)
  self._regions[#self._regions + 1] = fs
  if name then _G[name] = fs end
  return fs
end
local SCRIPTS = {
  OnTooltipSetItem=1, OnTooltipSetUnit=1, OnTooltipCleared=1,
  OnShow = 1, OnHide = 1, OnUpdate = 1, OnEvent = 1, OnEnter = 1, OnLeave = 1, OnClick = 1, OnMouseUp = 1,
  OnMouseDown = 1, OnDragStart = 1, OnDragStop = 1, OnMouseWheel = 1, OnKeyDown = 1, OnKeyUp = 1,
  OnGamePadButtonDown = 1, OnGamePadButtonUp = 1, OnGamePadStick = 1, OnEscapePressed = 1, OnEnterPressed = 1, OnTextChanged = 1,
  OnEditFocusGained = 1, OnEditFocusLost = 1, OnVerticalScroll = 1, OnScrollRangeChanged = 1, OnSizeChanged = 1,
  OnValueChanged = 1, OnLoad = 1, PreClick = 1, PostClick = 1, OnEnable = 1, OnDisable = 1, OnDoubleClick = 1, OnChar = 1,
}
function Frame:SetScript(name, fn)
  if not SCRIPTS[name] then error("SetScript: unknown script " .. tostring(name), 2) end
  if fn ~= nil and type(fn) ~= "function" then error("SetScript: handler must be a function", 2) end
  self._scripts[name] = fn
  if name == "OnUpdate" then MOCK.updaters[self] = fn and true or nil end
end
function Frame:GetScript(name) return self._scripts[name] end
function Frame:HasScript(name) return SCRIPTS[name] ~= nil end
function Frame:HookScript(name, fn)
  local old = self._scripts[name]
  self:SetScript(name, function(...) if old then old(...) end; fn(...) end)
end
-- Forever keeps the combat log from addons: registering or unregistering COMBAT_LOG_EVENT_UNFILTERED
-- is blocked ("blocked from an action only available to the Blizzard UI", UNKNOWN()), even in pcall.
local BLIZZARD_ONLY_EVENTS = { COMBAT_LOG_EVENT_UNFILTERED = true }
local function eventForbidden(ev, how)
  if not BLIZZARD_ONLY_EVENTS[ev] then return false end
  MOCK.forbidden = how .. " " .. ev
  problem("forbidden", how .. "(" .. ev .. ") from addon code: only the Blizzard UI may do it")
  return true
end
function Frame:RegisterEvent(ev)
  if not MOCK.knownEvents[ev] then error('Attempt to register unknown event "' .. tostring(ev) .. '"', 2) end
  if eventForbidden(ev, "RegisterEvent") then return end
  MOCK.events[ev] = MOCK.events[ev] or {}
  MOCK.events[ev][self] = true
end
-- A unit event for the units named only: MOCK.unitEvents[ev][frame] = { units }.
MOCK.unitEvents = {}
function Frame:RegisterUnitEvent(ev, ...)
  if not MOCK.knownEvents[ev] then error('Attempt to register unknown event "' .. tostring(ev) .. '"', 2) end
  if eventForbidden(ev, "RegisterUnitEvent") then return end
  if MOCK.events[ev] then MOCK.events[ev][self] = nil end
  MOCK.unitEvents[ev] = MOCK.unitEvents[ev] or {}
  MOCK.unitEvents[ev][self] = { ... }
end
function Frame:UnregisterEvent(ev)
  if eventForbidden(ev, "UnregisterEvent") then return end
  if MOCK.events[ev] then MOCK.events[ev][self] = nil end
  if MOCK.unitEvents[ev] then MOCK.unitEvents[ev][self] = nil end
end
function Frame:UnregisterAllEvents()
  for _, set in pairs(MOCK.events) do set[self] = nil end
  for _, set in pairs(MOCK.unitEvents) do set[self] = nil end
end
function Frame:IsEventRegistered(ev)
  return (MOCK.events[ev] and MOCK.events[ev][self]) or (MOCK.unitEvents[ev] and MOCK.unitEvents[ev][self] and true) or false
end
function Frame:SetFrameStrata(s) self._strata = s end
function Frame:GetFrameStrata() return self._strata or "MEDIUM" end
function Frame:SetFrameLevel(l) self._level = l end
-- like the client: a frame no one set a level on sits one above its parent
function Frame:GetFrameLevel()
  if self._level then return self._level end
  local p = rawget(self, "_parent")
  if type(p) == "table" and type(p.GetFrameLevel) == "function" then return p:GetFrameLevel() + 1 end
  return 1
end
function Frame:SetToplevel() end
function Frame:Raise() end
function Frame:SetMovable(on) self._movable = on end
function Frame:IsMovable() return self._movable end
-- Buttons take the mouse by default, other frames don't (like the client).
function Frame:EnableMouse(on) self._mouse = on and true or false end
function Frame:IsMouseEnabled()
  if self._mouse ~= nil then return self._mouse end
  return self._type == "Button" or self._type == "CheckButton"
end
function Frame:EnableMouseWheel(on) self._wheel = on and true or false end
function Frame:IsMouseWheelEnabled() return self._wheel or false end
-- Mouse motion (OnEnter/OnLeave) and clicks apart: a click-through frame still gets its tooltip.
function Frame:SetMouseClickEnabled(on) self._mouseClick = on and true or false end
function Frame:SetMouseMotionEnabled(on) self._mouseMotion = on and true or false end
function Frame:EnableKeyboard() end
function Frame:SetPropagateKeyboardInput() end
function Frame:SetClampedToScreen() end
function Frame:RegisterForDrag() end
function Frame:StartMoving()
  if not self._movable then error("Frame is not movable", 2) end
  self._moving = true
end
function Frame:StopMovingOrSizing() self._moving = false end
function Frame:GetChildren()
  MOCK.walked = (MOCK.walked or 0) + 1 -- lets tests measure how much the talent finder walks
  return unpack(self._children)
end
function Frame:GetNumChildren() return #self._children end
function Frame:GetRegions() return unpack(self._regions) end
function Frame:IsMouseOver() return MOCK.mouseOver[self] and true or false end
function IsMouseButtonDown(button) return MOCK.leftMouseDown and button=="LeftButton" or false end
function Frame:SetHitRectInsets() end
function Frame:SetID(id) self._id = id end
function Frame:GetID() return self._id or 0 end
function Frame:EnableGamePadButton(on) self._gamepad = on end
function Frame:SetPropagateGamePadInput(on) self._padPropagate = on end
function Frame:EnableGamePadStick(on) self._padStick = on end
function Frame:SetResizable() end
function Frame:SetUserPlaced() end
function Frame:IsUserPlaced() return false end
-- modern clients: only frames made with BackdropTemplate have backdrops
function Frame:SetBackdrop(b)
  if BackdropTemplateMixin and not self._backdropTemplate then error("SetBackdrop needs BackdropTemplate", 2) end
  if b == nil then self._backdrop = nil; return end -- like the client: nil takes the backdrop off
  if type(b) ~= "table" or type(b.edgeFile) ~= "string" then error("SetBackdrop: bad backdrop", 2) end
  self._backdrop = b
end
function Frame:SetBackdropColor(r, g, b) if not self._backdrop then error("SetBackdropColor without a backdrop", 2) end end
function Frame:SetBackdropBorderColor(r, g, b) if not self._backdrop then error("SetBackdropBorderColor without a backdrop", 2) end end
function Frame:SetClampRectInsets(l, r, t, b) self._clampInsets = { l or 0, r or 0, t or 0, b or 0 } end
function Frame:GetClampRectInsets() return unpack(self._clampInsets or { 0, 0, 0, 0 }) end
function Frame:SetParent(p)
  local old = self._parent
  if old and old._children then
    for i, c in ipairs(old._children) do if c == self then table.remove(old._children, i); break end end
  end
  self._parent = p
  if p then p._children[#p._children + 1] = self end
end

-- Button
inherit(Button, Frame)
function Button:RegisterForClicks(...) self._clicks = { ... } end
function Button:SetAttribute(key, value)
  secureCheck(self, "SetAttribute")
  self._attrs = self._attrs or {}
  self._attrs[key] = value
end
function Button:GetAttribute(key) return self._attrs and self._attrs[key] end
function Button:SetHighlightTexture(t) end
function Button:SetNormalTexture(t) end
function Button:SetPushedTexture(t) end
function Button:SetEnabled(on)
  local was = self._disabled or false
  self._disabled = not on
  local fn = was ~= self._disabled and self._scripts[on and "OnEnable" or "OnDisable"]
  if fn then fn(self) end
end
function Button:Enable() self:SetEnabled(true) end
function Button:Disable() self:SetEnabled(false) end
function Button:IsEnabled() return not self._disabled end
function Button:LockHighlight() self._lit = true end
function Button:UnlockHighlight() self._lit = false end
function Button:SetChecked(on) self._checked = on and true or false end
function Button:GetChecked() return self._checked or false end
function Button:SetCheckedTexture() end
function Button:Click(btn)
  if self._disabled then return end
  if self._type == "CheckButton" then self._checked = not self._checked end
  local was = MOCK.inClick
  MOCK.inClick = true -- a hardware event: protected auction house calls are allowed now
  fire(self, "PreClick", btn or "LeftButton", false)
  fire(self, "OnClick", btn or "LeftButton", false)
  fire(self, "PostClick", btn or "LeftButton", false)
  MOCK.inClick = was
end
function Button:SetText(s) ascii(s, "Button:SetText"); self._text = s end
function Button:GetText() return self._text end
function Button:GetFontString() return self._fs end

-- ScrollFrame
inherit(ScrollFrame, Frame)
function ScrollFrame:SetScrollChild(c) self._child = c end
function ScrollFrame:GetScrollChild() return self._child end
function ScrollFrame:GetVerticalScrollRange()
  local ch = self._child and self._child:GetHeight() or 0
  return math.max(0, ch - (self._h > 0 and self._h or 480))
end
function ScrollFrame:SetVerticalScroll(v)
  if type(v) ~= "number" then error("SetVerticalScroll: number expected", 2) end
  self._scroll = math.max(0, math.min(v, self:GetVerticalScrollRange()))
  fire(self, "OnVerticalScroll", self._scroll)
end
function ScrollFrame:GetVerticalScroll() return self._scroll or 0 end
function ScrollFrame:UpdateScrollChildRect() end
function ScrollFrame:SetHorizontalScroll() end

-- Slider
inherit(Slider, Frame)
function Slider:SetMinMaxValues(a, b) self._min, self._max = a, b end
function Slider:SetValue(v) self._value = v; fire(self, "OnValueChanged", v) end
function Slider:GetValue() return self._value or 0 end
function Slider:SetValueStep() end
function Slider:SetObeyStepOnDrag() end
function Slider:SetOrientation() end
function Slider:SetThumbTexture(t) if type(t) == "table" and t.SetPoint then t:SetPoint("CENTER", self, "CENTER", 0, 0) end end

-- EditBox
inherit(EditBox, Frame)
function EditBox:SetText(s) ascii(s, "EditBox:SetText"); self._text = s; fire(self, "OnTextChanged", false) end
function EditBox:GetText() return self._text or "" end
function EditBox:SetMultiLine(on) self._multi = on end
function EditBox:SetAutoFocus() end
function EditBox:SetFocus() self._focus = true; MOCK.focus = self end
function EditBox:ClearFocus() self._focus = false; if MOCK.focus == self then MOCK.focus = nil end end
function EditBox:HasFocus() return self._focus or false end
function EditBox:HighlightText(a, b) self._highlight = { a or 0, b or -1 } end
function EditBox:SetFontObject() end
function EditBox:SetFont() return true end
function EditBox:SetTextColor() end
function EditBox:SetMaxLetters() end
function EditBox:SetCursorPosition() end
function EditBox:SetTextInsets() end
function EditBox:SetJustifyH() end
function EditBox:SetSpacing() end
function EditBox:Insert(s) self._text = (self._text or "") .. s end

-- Animations
function AnimGroup:CreateAnimation(kind)
  local a = setmetatable({ _kind = kind, _dur = 0, _order = 1, _delay = 0, _group = self }, { __index = Anim })
  self._anims[#self._anims + 1] = a
  return a
end
function AnimGroup:SetLooping(l) self._loop = l end
function AnimGroup:SetToFinalAlpha() end
function AnimGroup:SetScript(name, fn) self._scripts[name] = fn end
function AnimGroup:GetScript(name) return self._scripts[name] end
function AnimGroup:IsPlaying() return self._playing end
function AnimGroup:Play()
  -- seen in game: an animated texture with a gradient draws as a solid white box in Forever
  local o = self._owner
  if o and o._type == "Texture" and o._grad then problem("animated gradient", "a faded texture is animated (white box in Forever)") end
  self._playing, self._elapsed = true, 0
  local byOrder = {}
  for _, a in ipairs(self._anims) do
    byOrder[a._order] = math.max(byOrder[a._order] or 0, a._delay + a._dur)
  end
  local total = 0
  for _, d in pairs(byOrder) do total = total + d end
  self._total = total
  MOCK.anims[self] = true
  if self._scripts.OnPlay then self._scripts.OnPlay(self) end
end
function AnimGroup:Stop()
  self._playing = false
  MOCK.anims[self] = nil
end
function AnimGroup:Pause() self._playing = false end
function AnimGroup:Finish() self._elapsed = self._total or 0 end
local ANIM_METHODS = { "SetOffset", "SetSmoothing", "SetFromAlpha", "SetToAlpha", "SetDegrees", "SetScaleFrom",
  "SetScaleTo", "SetScale", "SetOrigin", "SetChange", "SetTarget", "SetChildKey", "SetEndDelay" }
for _, m in ipairs(ANIM_METHODS) do Anim[m] = function() end end
function Anim:SetDuration(d) self._dur = d end
function Anim:SetOrder(o) self._order = o end
function Anim:SetStartDelay(d) self._delay = d end
function Anim:GetStartDelay() return self._delay end

----------------------------------------------------------------------------
-- CreateFrame and templates
----------------------------------------------------------------------------

-- PlayerModel (the step window's portrait): SetCreature records `_creature` (and counts `_asked`),
-- SetUnit `_unit`. Like the client, a creature that hasn't loaded (MOCK.modelFails) leaves the
-- model it showed before on screen: `_shows` is the creature drawn, and GetModelFileID reports that
-- model's file (nil only once ClearModel emptied it). A unit's model always loads. The minimal
-- client has no PlayerModel frame type.
local PlayerModel = setmetatable({}, { __index = Frame })
PlayerModel.__index = PlayerModel
function PlayerModel:SetCreature(id) self._creature, self._unit = id, nil; self._asked = (self._asked or 0) + 1 end
function PlayerModel:SetUnit(unit) self._unit, self._shows = unit, "unit:" .. unit end
function PlayerModel:ClearModel() self._creature, self._unit, self._shows = nil, nil, nil end
function PlayerModel:SetPortraitZoom(z) self._zoom = z end
function PlayerModel:SetCamera(c) self._camera = c end
function PlayerModel:GetModelFileID()
  if not self._unit and self._creature and not MOCK.modelFails then self._shows = self._creature end
  if self._shows then return 123 end
end

local CLASSES = { Frame = Frame, Button = Button, ScrollFrame = ScrollFrame, EditBox = EditBox, Slider = Slider,
  CheckButton = Button, StatusBar = Frame, GameTooltip = Frame, PlayerModel = PlayerModel }

function CreateFrame(kind, name, parent, template)
  local class = CLASSES[kind]
  if kind == "PlayerModel" and MOCK.minimal then class = nil end
  if not class then error("CreateFrame: unknown frame type " .. tostring(kind), 2) end
  if parent == nil and UIParent and kind ~= "GameTooltip" then parent = nil end
  local f = new(class, kind, parent, name)
  f._isFrame = true
  if parent then parent._children[#parent._children + 1] = f end
  MOCK.frames[#MOCK.frames + 1] = f
  f._idx = #MOCK.frames
  if name then _G[name] = f end
  if template then
    for t in tostring(template):gmatch("[^,%s]+") do
      if t == "UIPanelCloseButton" then
        f:SetSize(32, 32)
        f:SetScript("OnClick", function(self) self:GetParent():Hide() end)
      elseif t == "UIPanelScrollFrameTemplate" then
        f.ScrollBar = CreateFrame("Slider", name and name .. "ScrollBar" or nil, f)
      elseif MOCK.disabledTemplates[t] then
        error("CreateFrame: unknown template " .. t, 2)
      elseif t == "BackdropTemplate" then
        f._backdropTemplate = true
      elseif t == "UICheckButtonTemplate" then
        if kind ~= "CheckButton" then error("UICheckButtonTemplate needs a CheckButton", 2) end
        f:SetSize(32, 32)
      elseif t == "SecureActionButtonTemplate" then
        f._secure = true
      elseif t == "UIPanelButtonTemplate" then
        -- the red panel art in three pieces and the label's font string (GetFontString; the
        -- button's own text stays in `_text`), like the client's template
        for _, k in ipairs({ "Left", "Middle", "Right" }) do
          f[k] = f:CreateTexture(nil, "BACKGROUND")
          f[k]:SetTexture("Interface\\Buttons\\UI-Panel-Button-Up")
        end
        f._fs = f:CreateFontString(nil, "OVERLAY")
        f._fs:SetPoint("CENTER", f, "CENTER", 0, 0)
      elseif t == "GameTooltipTemplate" then
        MOCK.dressTooltip(f, name)
      elseif t == "InputBoxTemplate" then
        -- nothing extra needed
      else
        error("CreateFrame: unknown template " .. t, 2)
      end
    end
  end
  return f
end

----------------------------------------------------------------------------
-- Globals
----------------------------------------------------------------------------

UIParent = CreateFrame("Frame", "UIParent")
UIParent:SetSize(1920, 1080)
UIParent._top, UIParent._bottom = 1080, 0
WorldFrame = CreateFrame("Frame", "WorldFrame")

-- The game's Options > AddOns list: canvas categories (Settings, gone in the minimal client) and the
-- old InterfaceOptions_AddCategory. MOCK.optionPanels[name] = the frame; MOCK.openOptions(name)
-- shows one page (and hides the others), like picking it in the list.
MOCK.optionPanels, MOCK.optionOrder = {}, {}
local function addOptionPanel(frame, name, parent)
  if type(name) ~= "string" or name == "" then error("option category needs a name", 3) end
  if MOCK.optionPanels[name] then error("option category registered twice: " .. name, 3) end
  MOCK.optionPanels[name] = frame
  MOCK.optionOrder[#MOCK.optionOrder + 1] = { name = name, parent = parent }
end
local categoryID = 0
local function newCategory(name, frame)
  categoryID = categoryID + 1
  local id = categoryID
  return { name = name, frame = frame, GetID = function() return id end }
end
Settings = {}
function Settings.RegisterCanvasLayoutCategory(frame, name)
  addOptionPanel(frame, name)
  return newCategory(name, frame)
end
function Settings.RegisterCanvasLayoutSubcategory(parent, frame, name)
  if type(parent) ~= "table" or not parent.GetID then error("subcategory needs its parent category", 2) end
  addOptionPanel(frame, parent.name .. "/" .. name, parent.name)
  return newCategory(parent.name .. "/" .. name, frame)
end
function Settings.RegisterAddOnCategory(category) MOCK.addonCategory = category.name end
function Settings.OpenToCategory(id) MOCK.openedCategory = id end
function InterfaceOptions_AddCategory(frame)
  addOptionPanel(frame, frame.parent and (frame.parent .. "/" .. frame.name) or frame.name, frame.parent)
end
function InterfaceOptionsFrame_OpenToCategory(frame) MOCK.openedCategory = frame end
function MOCK.openOptions(name)
  local shown
  for key, frame in pairs(MOCK.optionPanels) do
    if key ~= name and frame:IsShown() then frame:Hide() end
  end
  shown = MOCK.optionPanels[name]
  if not shown then error("no option category " .. tostring(name), 2) end
  shown:Show()
  return shown
end

Minimap = CreateFrame("Frame", "Minimap", UIParent)
Minimap:SetSize(140, 140)
Minimap._cx, Minimap._cy = 1780, 940
-- Zoom level (MOCK.minimapZoom, 0-5), indoors (MOCK.indoors), console variables (MOCK.cvars).
function Minimap:GetZoom() return MOCK.minimapZoom or 0 end
function IsIndoors() return MOCK.indoors or false end
MOCK.cvars = {}
function GetCVar(name) return MOCK.cvars and MOCK.cvars[name] end
function SetCVar(name, value)
  MOCK.cvars = MOCK.cvars or {}
  if MOCK.cvars[name] == nil then return false end
  MOCK.cvars[name] = tostring(value)
  return true
end
-- Raid target markers: MOCK.marks[unit] (the target only, as the mock has one target).
MOCK.marks = {}
function GetRaidTargetIndex(unit) return MOCK.marks[unit] end
function SetRaidTarget(unit, index) MOCK.marks[unit] = index ~= 0 and index or nil end

-- The world map: a canvas (ScrollContainer.Child, 1002 x 668) showing MOCK.worldMapID.
WorldMapFrame = CreateFrame("Frame", "WorldMapFrame", UIParent)
WorldMapFrame:Hide()
WorldMapFrame.ScrollContainer = CreateFrame("Frame", nil, WorldMapFrame)
WorldMapFrame.ScrollContainer.Child = CreateFrame("Frame", nil, WorldMapFrame.ScrollContainer)
WorldMapFrame.ScrollContainer.Child:SetSize(1002, 668)
-- The map's zoom: the canvas (Child) is drawn this many times larger (MOCK.canvasScale).
function WorldMapFrame.ScrollContainer:GetCanvasScale() return MOCK.canvasScale or 1 end
-- The map's pin frame levels (its art draws above the canvas's own level): a known pin type gets
-- its level, an unknown one errors like the client's manager.
local pinLevels = { PIN_FRAME_LEVEL_AREA_POI = 2000 }
function WorldMapFrame:GetPinFrameLevelsManager()
  return { GetValidFrameLevel = function(_, kind)
    return pinLevels[kind] or error("unknown pin frame level type " .. tostring(kind))
  end }
end
function WorldMapFrame:GetMapID() return MOCK.worldMapID end
function WorldMapFrame:OnMapChanged() end

-- The vendor window (MOCK.openMerchant shows it).
MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent)
MerchantFrame:SetSize(336, 447)
MerchantFrame:Hide()

local function itemTooltip(name)
  local tip=CreateFrame("Frame",name,UIParent)
  tip:Hide()
  function tip:SetOwner(owner,anchor) self._owner=owner;self._lines={} end
  function tip:GetOwner() return self._owner end
  function tip:SetText(s) ascii(s,name..":SetText");self._lines={s} end
  function tip:AddLine(s) ascii(s,name..":AddLine");self._lines[#self._lines+1]=s end
  function tip:AddDoubleLine(a,b) ascii(a,name);ascii(b,name);self._lines[#self._lines+1]=a.."  "..b end
  function tip:ClearLines() self._lines={} end
  -- the client's tooltip lines as <name>TextLeftN font strings (made here on demand)
  function tip:NumLines() return #(self._lines or {}) end
  for i = 1, 40 do
    _G[name.."TextLeft"..i] = { GetText = function() return (tip._lines or {})[i] end }
  end
  function tip:SetItemByID(id) return self:SetHyperlink("item:"..tostring(id)) end
  function tip:SetBagItem(bag, slot)
    local it = bag == 0 and MOCK.bagItems and MOCK.bagItems[slot]
    if not it or it.empty then return false end
    self:SetHyperlink("item:"..tostring(it.id)); self._lootName=it.name
    return true
  end
  function tip:IsOwned(f) return self._owner==f end
  function tip:GetItem() return self._lootName,self._lootLink end
  function tip:SetHyperlink(link)
    self:ClearLines();self._lootLink=link;self._lootName="Item"
    -- MOCK.tipSellLine: the game's own "Sell Price:" line (at a vendor, on some compare tooltips)
    if MOCK.tipSellLine then self._lines[1]="Sell Price: 33" end
    local clear=self:GetScript("OnTooltipCleared");if clear then clear(self) end
    local set=self:GetScript("OnTooltipSetItem");if set then set(self) end
    self:Show()
  end
  return tip
end
-- A tooltip of the addon's own from the client's template (LevelingCodexTooltip): it keeps its lines like
-- the game's, and the game's repeats them, so a scenario reads GameTooltip._lines for either.
function MOCK.dressTooltip(f,name)
  local own=itemTooltip(name)
  for k,v in pairs(own) do if type(v)=="function" then f[k]=v end end
  _G[name]=f
  f.NineSlice=CreateFrame("Frame",nil,f)
  f.TextLeft1=f:CreateFontString(nil,"ARTWORK","GameFontNormal")
  for _,k in ipairs({"SetOwner","SetText","AddLine","AddDoubleLine"}) do
    local before=f[k]
    f[k]=function(self,...) before(self,...);GameTooltip[k](GameTooltip,...) end
  end
  f:Hide()
end
GameTooltip=itemTooltip("GameTooltip")
ItemRefTooltip=itemTooltip("ItemRefTooltip")

function GameTooltip:SetSpellBookItem(slot)
  self._spellName = (MOCK.professionSpells or {})[slot]
  self:SetText(self._spellName or "")
  return self._spellName ~= nil
end
function GameTooltip:GetSpell() return self._spellName end

DEFAULT_CHAT_FRAME = CreateFrame("Frame", "ChatFrame1", UIParent)
function DEFAULT_CHAT_FRAME:AddMessage(s)
  if type(s) ~= "string" then error("AddMessage: string expected", 2) end
  ascii(s, "chat")
  MOCK.chat[#MOCK.chat + 1] = s
end

-- font objects (GetFont gives the face, size and flags)
for name, size in pairs({ GameFontNormal = 12, GameFontNormalSmall = 10, GameFontNormalLarge = 16, GameFontNormalHuge = 20,
    GameFontHighlight = 12, GameFontHighlightSmall = 10, GameFontDisableSmall = 10, ChatFontNormal = 14 }) do
  _G[name] = { GetFont = function() return "Fonts\FRIZQT__.TTF", size, "" end }
end

UISpecialFrames = {}
-- Override bindings (protected in combat, like the client). The most recent binding of a key wins.
MOCK.overrides = {}
function SetOverrideBindingClick(owner, priority, key, button, mouse)
  if MOCK.combat then error("SetOverrideBindingClick: protected in combat", 2) end
  if type(key) ~= "string" or type(button) ~= "string" then error("SetOverrideBindingClick: key and button name expected", 2) end
  for i = #MOCK.overrides, 1, -1 do
    local o = MOCK.overrides[i]
    if o.owner == owner and o.key == key then table.remove(MOCK.overrides, i) end
  end
  MOCK.overrides[#MOCK.overrides + 1] = { owner = owner, key = key, button = button }
end
function ClearOverrideBindings(owner)
  if MOCK.combat then error("ClearOverrideBindings: protected in combat", 2) end
  for i = #MOCK.overrides, 1, -1 do
    if MOCK.overrides[i].owner == owner then table.remove(MOCK.overrides, i) end
  end
end
-- Escape (and the pad's B): an override binding of ESCAPE clicks its button; otherwise the game's
-- CloseSpecialWindows walks UISpecialFrames, where any addon's name taints the press (Forever then
-- forbids SetPreferredGamepadInteractTarget).
function MOCK.pressEscape()
  for i = #MOCK.overrides, 1, -1 do
    local o = MOCK.overrides[i]
    if o.key == "ESCAPE" then
      local b = _G[o.button]
      if b then MOCK.fire(b, "OnClick", "LeftButton", false) end
      return "override"
    end
  end
  for _, name in ipairs(UISpecialFrames) do
    if type(name) == "string" and name:find("^LevelingCodex") then
      problem("forbidden", "SetPreferredGamepadInteractTarget() after CloseSpecialWindows read " .. name)
    end
    local f = _G[name]
    if f and f.IsShown and f:IsShown() then f:Hide() end
  end
  return "special"
end
SlashCmdList = {}
tinsert = table.insert
tremove = table.remove
strlower = string.lower
strupper = string.upper
strfind = string.find
format = string.format
function strtrim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function strsplit(sep, s)
  local out = {}
  for piece in (s .. sep):gmatch("(.-)" .. sep:gsub("%p", "%%%0")) do out[#out + 1] = piece end
  return unpack(out)
end

function GetTime() return MOCK.time end
function UnitIsAFK(unit) return unit == "player" and MOCK.afk or false end
function time() return 1700000000 + math.floor(MOCK.time) end
-- Other players around you (JourneySocial): MOCK.units[unit] = { name, friend, class, race, level, guild, hidden }
-- for nameplateN / mouseover / target (a unit there wins over MOCK.target); UnitExists, UnitIsFriend, UnitIsVisible
-- and UnitIsUnit read it. Party members count as visible unless .hidden.
MOCK.units = {}
function UnitExists(unit)
  if unit == "softinteract" then return MOCK.softTarget ~= nil and MOCK.softTarget.unit == true end
  if MOCK.units[unit] then return true end
  if MOCK.partyMember(unit) then return true end
  if unit == "player" then return true end
  if unit == "target" then return MOCK.target ~= nil end
  return false
end
function UnitIsFriend(a, unit)
  local u = MOCK.units[unit]
  if u then return u.friend ~= false end
  if MOCK.partyMember(unit) then return true end
  if unit == "target" and MOCK.target then return not MOCK.target.hostile end
  return false
end
function UnitIsVisible(unit)
  local u = MOCK.units[unit] or MOCK.partyMember(unit)
  if u then return not u.hidden end
  return unit == "player"
end
function UnitIsUnit(a, b) return a == b end
function UnitLevel(unit)
  local u = MOCK.units[unit]
  if u then return u.level end
  local m = MOCK.partyMember(unit)
  if m then return m.level end
  if unit == "target" and MOCK.target and MOCK.target.level then return MOCK.target.level end
  return MOCK.level
end
function UnitName(unit)
  local u = MOCK.units[unit]
  if u then return u.name, u.realm end
  local m = MOCK.partyMember(unit)
  if m then return m.name, m.realm end
  if unit == "target" and MOCK.target then return MOCK.target.name end
  if unit == "NPC" and MOCK.tradeName then return MOCK.tradeName end
  return MOCK.playerName or "Tester"
end
local CLASS_NAMES = { WARRIOR = "Warrior", MAGE = "Mage", HUNTER = "Hunter", ROGUE = "Rogue", PRIEST = "Priest",
  PALADIN = "Paladin", SHAMAN = "Shaman", WARLOCK = "Warlock", DRUID = "Druid" }
function UnitClass(unit)
  local m = MOCK.units[unit] or MOCK.partyMember(unit)
  if unit == "target" and MOCK.target and MOCK.target.class then m = { class = MOCK.target.class } end
  local class = m and m.class or MOCK.class
  return CLASS_NAMES[class] or class, class
end
function InCombatLockdown() return MOCK.combat end
function GetCursorPosition() return MOCK.cursor[1], MOCK.cursor[2] end
-- MOCK.sounds records { id, channel } for each sound played.
function PlaySound(id, channel)
  MOCK.sounds = MOCK.sounds or {}
  MOCK.sounds[#MOCK.sounds + 1] = { id = id, channel = channel }
end
SOUNDKIT = { LEVEL_UP = 888 }
function ReloadUI() error("ReloadUI is protected in Forever", 2) end
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function GetMinimapShape() return MOCK.minimapShape or "ROUND" end
function IsShiftKeyDown() return MOCK.shift or false end
function IsControlKeyDown() return MOCK.ctrl or false end

-- quest tracker (opt-in, made by scenarios): its settings and its tracker frame.
-- MOCK.makequest tracker{ autoAccept, autocomplete, modifier = "shift", legacyAccept, tracker = false, cx,
--   announce = { channel = "party", objectives, items, shutUp } }
function MOCK.makeQuestProvider(opts)
  opts = opts or {}
  local profile = { autocomplete = opts.autocomplete == true, autoModifier = opts.modifier or "shift" }
  if opts.announce then
    profile.questAnnounceChannel = opts.announce.channel or "party"
    profile.questAnnounceObjectives = opts.announce.objectives == true
    profile.questAnnounceItems = opts.announce.items == true
    profile.questieShutUp = opts.announce.shutUp == true
  end
  if opts.legacyAccept then profile.autoaccept = true else profile.autoAccept = { enabled = opts.autoAccept == true } end
  Questie = { db = { profile = profile } }
  local tracker = _G.Questie_BaseFrame
  if opts.tracker == false then
    if tracker then tracker:Hide() end
    return
  end
  if not tracker then
    tracker = CreateFrame("Frame", "Questie_BaseFrame", UIParent)
    tracker:SetSize(280, 400)
  end
  tracker._cx, tracker._cy = opts.cx or 1700, 700
  tracker:Show()
end

-- quest database's quest data API (opt-in, made by scenarios), a new table on every call.
-- MOCK.makequest database{ contract = 4, quests = { [id] = { objectives } }, npcs/objects = { [id] = { name, spawns } },
--   items = { [id] = { name, npcDrops, objectDrops } }, zones = "return {...}", noZones }
-- Entity getters raise while MOCK.quest databaseError is set.
function MOCK.makeQuestDataProvider(opts)
  opts = opts or {}
  local contract = opts.contract or 4
  local function getter(source, field)
    return function(id)
      if MOCK.questDataError then error("mock read error", 2) end
      local row = source and source[id]
      return row and row[field]
    end
  end
  local npcs, objects, items = opts.npcs or {}, opts.objects or {}, opts.items or {}
  local zoneDB = not opts.noZones and { private = {
    areaIdToUiMapId = opts.zones or "return { [12] = 1429, [40] = 1436 }",
    areaIdToUiMapIdOverride = "return { [0] = 0 }",
  } } or nil
  LibQuestieDB = {
    contractVersion = contract, minSupportedContract = 1, readMode = "baked",
    RequireContract = function(n)
      if type(n) == "number" and n >= 1 and n <= contract then return true end
      return false, "quest data contract " .. contract .. " does not support " .. tostring(n)
    end,
    Quest = { objectives = getter(opts.quests or {}, "objectives") },
    Npc = { name = getter(npcs, "name"), spawns = getter(npcs, "spawns") },
    Object = { name = getter(objects, "name"), spawns = getter(objects, "spawns") },
    Item = { name = getter(items, "name"), npcDrops = getter(items, "npcDrops"), objectDrops = getter(items, "objectDrops") },
    Support = { Get = function(name) if name == "ZoneDB" then return zoneDB end end },
  }
end

-- external UI (opt-in: run.py's "eui" step makes it before the addon loads, like the real one, which
-- the .toc lists as an optional dependency). Its public skin API (SKINNING_API.md, apiVersion 4):
-- RegisterSkin(name, fn) queues; the callbacks run once, at PLAYER_LOGIN before anything
-- else hears it (external UI loads first), or at MOCK.euiDispatch() with opts.manual; never with
-- opts.off (the player turned third-party skins off). The facade records each call in MOCK.eui.calls
-- and, like the real engine, fades every texture of a frame it skins. Shell, Panel, Inset and Button
-- keep the frame for MOCK.euiRestrip(), which fades them all again (external UI does that when some
-- Blizzard windows open), sparing only the textures the facade made itself. MOCK.euiLooks(accent)
-- changes the accent colour and calls every OnLooksChanged callback.
-- MOCK.makeexternal UI{ manual, off, accent = { r, g, b }, style = "eui" / "modern" }
function MOCK.makeSkinProvider(opts)
  opts = opts or {}
  local E = { calls = {}, skinned = {}, restrip = {}, own = {}, looks = {}, registry = {}, fired = {},
    accent = opts.accent or { 0.047, 0.824, 0.616 }, style = opts.style or "eui", off = opts.off,
    font = "Interface\\AddOns\\TestSkinProvider\\media\\fonts\\UI.ttf" }
  MOCK.eui = E
  local function fade(frame)
    for _, r in ipairs({ frame:GetRegions() }) do
      if r:IsObjectType("Texture") and not E.own[r] then r:SetAlpha(0) end
    end
  end
  local function skin(kind, keep)
    return function(frame, o)
      E.calls[#E.calls + 1] = { kind, frame, o }
      if type(frame) ~= "table" or E.skinned[frame] then return end -- idempotent, like the real one
      E.skinned[frame] = kind
      fade(frame)
      if keep then E.restrip[frame] = true end
      local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
      bg:SetColorTexture(0.08, 0.08, 0.08, 0.92)
      bg:SetAllPoints(frame)
      E.own[bg] = true
    end
  end
  local S = { apiVersion = 4 }
  for _, k in ipairs({ "Shell", "Panel", "Inset", "Button" }) do S[k] = skin(k, true) end
  for _, k in ipairs({ "CloseButton", "Checkbox", "EditBox", "ScrollBar", "PageButton", "Tab" }) do S[k] = skin(k, false) end
  function S.Font(fs)
    E.calls[#E.calls + 1] = { "Font", fs }
    local _, size, flags = fs:GetFont()
    fs:SetFont(E.font, size or 12, flags or "")
  end
  function S.IsEnabled() return not E.off end
  function S.GetStyle() return E.style end
  function S.GetAccentColor() return E.accent[1], E.accent[2], E.accent[3] end
  function S.GetPanelColor() return 0.08, 0.08, 0.08, 0.92 end
  function S.GetFont() return E.font, "" end
  function S.OnLooksChanged(fn) E.looks[#E.looks + 1] = fn end
  E.S = S
  local function dispatch(entry)
    if E.fired[entry.name] or E.off then return end
    E.fired[entry.name] = true
    local ok, err = pcall(entry.apply, S)
    if not ok then problem("lua", "external UI skin callback: " .. tostring(err)) end
  end
  EllesmereUI = {
    RegisterSkin = function(name, fn)
      local entry = { name = name, apply = fn }
      E.registry[#E.registry + 1] = entry
      if E.loginDone then dispatch(entry) end
    end,
  }
  function MOCK.euiDispatch()
    E.loginDone = true
    for _, entry in ipairs(E.registry) do dispatch(entry) end
  end
  function MOCK.euiRestrip() for frame in pairs(E.restrip) do fade(frame) end end
  function MOCK.euiLooks(accent)
    E.accent = accent
    for _, fn in ipairs(E.looks) do fn() end
  end
  if not opts.manual then
    local event = MOCK.event
    MOCK.event = function(name, ...)
      if name == "PLAYER_LOGIN" and not E.loginDone then MOCK.euiDispatch() end
      return event(name, ...)
    end
  end
end

function MOCK.fileID(path)
  local k = path:lower()
  if not MOCK.fileIDs[k] then MOCK.fileIDs[k] = MOCK.nextFileID; MOCK.nextFileID = MOCK.nextFileID + 1 end
  return MOCK.fileIDs[k]
end
function GetFileIDFromPath(path) return MOCK.fileID(path) end

-- Soft targeting (NodeSparkle.lua): MOCK.softTarget = { object = true, cursor = "Mine" / "UnableGather" / ...,
-- far (out of interact range), unit = true (a living unit), dead, player }. Its nameplate (MOCK.softPlate, a
-- frame with a UnitFrame) only exists while the cvar SoftTargetNameplateInteract is "1", like the client's.
-- MOCK.worldPos = { y, x } for UnitPosition("player"). All gone in the minimal client.
function UnitIsGameObject(unit) return unit == "softinteract" and MOCK.softTarget ~= nil and MOCK.softTarget.object == true end
function SetUnitCursorTexture(tex, unit)
  local t = unit == "softinteract" and MOCK.softTarget
  if not (t and t.cursor) then return false end
  tex:SetTexture("Interface\\Cursor\\" .. t.cursor)
  return true
end
function UnitIsInInteractRange(unit)
  if unit == "softinteract" and MOCK.softTarget then return not MOCK.softTarget.far end
  return false
end
function UnitPosition(unit) if unit == "player" and MOCK.worldPos then return MOCK.worldPos[1], MOCK.worldPos[2], 0, 0 end end
C_NamePlate = { GetNamePlateForUnit = function(unit)
  if unit ~= "softinteract" or not MOCK.softTarget or MOCK.cvars.SoftTargetNameplateInteract ~= "1" then return nil end
  if not MOCK.softPlate then
    MOCK.softPlate = CreateFrame("Frame", nil, UIParent)
    MOCK.softPlate.UnitFrame = CreateFrame("Frame", nil, MOCK.softPlate)
  end
  return MOCK.softPlate
end }
-- Turn soft targeting's pick into t (nil = nothing), as the client does.
function MOCK.setSoftTarget(t)
  MOCK.softTarget = t
  MOCK.event("PLAYER_SOFT_INTERACT_CHANGED", nil, t and "GameObject-0-1-2-3-1731-0" or nil)
end

-- MOCK.spellIDs[lower name] = the ID your highest rank has now (nil = not learned)
C_Spell = { GetSpellName = function(id) return MOCK.spells[id] end,
  GetSpellIDForSpellIdentifier = function(name) return (MOCK.spellIDs or {})[tostring(name)] end }
BackdropTemplateMixin = {}
CLASS_ICON_TCOORDS = {}
for i, c in ipairs({ "WARRIOR", "MAGE", "ROGUE", "DRUID", "HUNTER", "SHAMAN", "PRIEST", "WARLOCK", "PALADIN" }) do
  local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
  CLASS_ICON_TCOORDS[c] = { col * 0.25, col * 0.25 + 0.25, row * 0.25, row * 0.25 + 0.25 }
end
C_Texture = { GetAtlasInfo = function(name) if MOCK.atlases[name] then return { width = 64, height = 64 } end end }
for _, a in ipairs({ "talents-node-circle-yellow", "talents-node-square-yellow", "talents-node-choice-yellow",
    "talents-node-circle-mask", "talents-node-square-mask", "talents-node-choice-mask" }) do
  MOCK.atlases[a] = true
end
-- The client's crosshair cursors (the cursor art without its pointer), 32 to 128 px.
for _, icon in ipairs({ "quest", "questturnin", "attack", "lootall", "taxi", "innkeeper", "buy", "trainer" }) do
  for _, size in ipairs({ 32, 48, 64, 96, 128 }) do MOCK.atlases["crosshair_" .. icon .. "_" .. size] = true end
end
-- The screen in pixels (MOCK.screenHeight, 1080 unless a scenario sets it).
function GetPhysicalScreenSize()
  local h = MOCK.screenHeight or 1080
  return math.floor(h * 16 / 9 + 0.5), h
end
function SetPortraitToTexture(tex, path)
  if type(path) ~= "string" and type(path) ~= "number" then error("SetPortraitToTexture: bad texture", 2) end
  tex._tex, tex._round = path, true
end
function GetBuildInfo() return "1.60.1", "99999", "Nov 1 2026", 16001 end
C_AddOns = { GetAddOnMetadata = function(addon, key) if key == "Version" then return "@project-version@" end end }
-- Loaded add-ons (MOCK.addons) and the game's add-on profiler: MOCK.profiler[name][metric] = value
-- (3 = the last frame's ms, 4 = the longest, 6-9 = frames over 5/10/50/100 ms); gone in the minimal client.
MOCK.addons = { "LevelingCodex", "LevelingCodex_QuestGuide", "Questie" }
MOCK.profiler = {}
function C_AddOns.GetNumAddOns() return #MOCK.addons end
function C_AddOns.GetAddOnInfo(i) local n = MOCK.addons[i]; return n, n end
function C_AddOns.IsAddOnLoaded(i) return MOCK.addons[i] ~= nil end
C_AddOnProfiler = {
  GetAddOnMetric = function(name, metric) local m = MOCK.profiler[name]; return m and m[metric] or 0 end,
  GetApplicationMetric = function(metric) local m = MOCK.profiler.app; return m and m[metric] or 0 end,
}
MOCK.addonMemory = {}
function UpdateAddOnMemoryUsage() end
function GetAddOnMemoryUsage(name) return MOCK.addonMemory[name] or 1024 end

-- Talent points: Forever's trait system, and the classic call.
local function unspentNow()
  if MOCK.unspent then return MOCK.unspent end
  return MOCK.level >= 10 and 1 or 0
end
C_ClassTalents = { GetActiveConfigID = function() return 7 end }
C_Traits = {
  GetConfigInfo = function(id) return { ID = id, treeIDs = { 101 } } end,
  GetTreeCurrencyInfo = function(configID, treeID, excludeStaged)
    return { { traitCurrencyID = 55, quantity = unspentNow(), maxQuantity = 51, spent = 0 } }
  end,
}
function UnitCharacterPoints(unit) return unspentNow() end
-- the tree's layout: MOCK.traitNodes[nodeID] = { posX, posY, spellID, rank } (empty = no layout yet;
-- rank = points you have in it, read as the node's ranksPurchased)
MOCK.traitNodes = {}
C_Traits.GetTreeNodes = function(treeID)
  local ids = {}
  for id in pairs(MOCK.traitNodes) do ids[#ids + 1] = id end
  table.sort(ids)
  return ids
end
C_Traits.GetNodeInfo = function(configID, nodeID)
  local n = MOCK.traitNodes[nodeID]
  if n then
    return { ID = nodeID, posX = n.posX, posY = n.posY, entryIDs = { nodeID }, activeEntry = { entryID = nodeID },
      ranksPurchased = n.rank or 0, currentRank = n.rank or 0 }
  end
end
C_Traits.GetEntryInfo = function(configID, entryID) return { definitionID = entryID } end
C_Traits.GetDefinitionInfo = function(defID)
  local n = MOCK.traitNodes[defID]
  return n and { spellID = n.spellID } or nil
end
-- Spending points (only from a click, like the other protected calls): PurchaseRank stages a rank,
-- CommitConfig applies what's staged; MOCK.purchaseRefuse[nodeID] refuses one, MOCK.commitFails the commit.
MOCK.traitStaged, MOCK.traitCommits, MOCK.traitRollbacks = {}, 0, 0
C_Traits.PurchaseRank = function(configID, nodeID)
  if not MOCK.inClick then problem("hardware", "PurchaseRank outside a click"); error("PurchaseRank: blocked", 2) end
  local n = MOCK.traitNodes[nodeID]
  if not n or (MOCK.purchaseRefuse and MOCK.purchaseRefuse[nodeID]) then return false end
  if #MOCK.traitStaged >= unspentNow() then return false end
  MOCK.traitStaged[#MOCK.traitStaged + 1] = nodeID
  return true
end
C_Traits.CommitConfig = function(configID)
  if not MOCK.inClick then problem("hardware", "CommitConfig outside a click"); error("CommitConfig: blocked", 2) end
  if MOCK.commitFails then return false end
  for _, id in ipairs(MOCK.traitStaged) do
    MOCK.traitNodes[id].rank = (MOCK.traitNodes[id].rank or 0) + 1
  end
  MOCK.unspent = math.max(0, unspentNow() - #MOCK.traitStaged)
  MOCK.traitStaged = {}
  MOCK.traitCommits = MOCK.traitCommits + 1
  return true
end
C_Traits.RollbackConfig = function(configID)
  MOCK.traitStaged = {}
  MOCK.traitRollbacks = MOCK.traitRollbacks + 1
  return true
end
function GetSpellInfo(id) return MOCK.spells[id] end
-- The spellbook (classic tab calls): MOCK.spellBook = { { "Name", "Rank N" }, ... }; nil = no tabs.
function GetNumSpellTabs() return MOCK.spellBook and 1 or 0 end
function GetSpellTabInfo(tab) if MOCK.spellBook and tab == 1 then return "General", nil, 0, #MOCK.spellBook end end
function GetSpellBookItemName(i) local s = MOCK.spellBook and MOCK.spellBook[i]; if s then return s[1], s[2] end end

-- Minimap tracking (C_Minimap). MOCK.tracking[i] = { name, texture, active, category, spellID }.
-- Like Classic, only one "spell" tracking is on at a time unless MOCK.multiTrack.
MOCK.tracking = {}
MOCK.trackCalls = {}
MOCK.dead = false
C_Minimap = {
  -- The minimap's view radius in yards (MOCK.viewRadius; nil = the client doesn't say).
  GetViewRadius = function() return MOCK.viewRadius end,
  GetNumTrackingTypes = function() return #MOCK.tracking end,
  GetTrackingInfo = function(i)
    local t = MOCK.tracking[i]
    if t then return t.name, t.texture, t.active, t.category, false, t.spellID end
  end,
  SetTracking = function(i, on)
    local t = MOCK.tracking[i]
    if not t then error("SetTracking: bad index", 2) end
    if MOCK.combat then problem("tracking", "tracking changed in combat (" .. t.name .. ")") end
    MOCK.trackCalls[#MOCK.trackCalls + 1] = { name = t.name, on = on and true or false }
    if on and t.category == "spell" and not MOCK.multiTrack then
      for _, o in ipairs(MOCK.tracking) do if o.category == "spell" then o.active = false end end
    end
    t.active = on and true or false
    MOCK.event("MINIMAP_UPDATE_TRACKING")
  end,
}
function UnitIsDeadOrGhost(unit)
  local m = MOCK.partyMember(unit)
  if m then return m.dead or false end
  return MOCK.dead
end
-- the vanilla calls (kept in the minimal client, which has no C_Minimap)
function GetTrackingTexture()
  for _, t in ipairs(MOCK.tracking) do if t.active and t.category == "spell" then return t.texture end end
end
function IsSpellKnown(id)
  for _, t in ipairs(MOCK.tracking) do if t.spellID == id then return true end end
  return false
end

-- Professions. MOCK.skills[i] = { name, rank, max }. Retail-style GetProfessions/GetProfessionInfo
-- (gone in the minimal client) and the classic skill list (always there, with a header row).
MOCK.skills = {}
MOCK.bags = {}       -- item name -> count (GetItemCount)
MOCK.faction, MOCK.race = nil, nil
local SECONDARY = { Cooking = true, Fishing = true, ["First Aid"] = true }
function MOCK.setSkill(name, rank, max)
  local s
  for _, x in ipairs(MOCK.skills) do if x.name == name then s = x end end
  if not s then s = { name = name }; MOCK.skills[#MOCK.skills + 1] = s end
  s.rank, s.max = rank, max
  MOCK.event("SKILL_LINES_CHANGED")
  MOCK.event("CHAT_MSG_SKILL", "Your skill in " .. name .. " has increased to " .. rank .. ".")
end
function MOCK.removeSkill(name)
  for i, skill in ipairs(MOCK.skills) do
    if skill.name == name then
      table.remove(MOCK.skills, i)
      MOCK.event("SKILL_LINES_CHANGED")
      return
    end
  end
end
function GetProfessions()
  local primary, secondary = {}, {}
  for i, s in ipairs(MOCK.skills) do
    if SECONDARY[s.name] then secondary[s.name] = i
    else primary[#primary + 1] = i end
  end
  return primary[1], primary[2], nil, secondary.Fishing, secondary.Cooking, secondary["First Aid"]
end
function GetProfessionInfo(i)
  local s = MOCK.skills[i]
  if s then return s.name, 136241, s.rank, s.max, 0, 0, 0, 0 end
end
-- MOCK.skillsCollapsed: the player closed the heading, so the list hides the lines under it.
function GetNumSkillLines() return MOCK.skillsCollapsed and 1 or #MOCK.skills + 1 end
function GetSkillLineInfo(i)
  if i == 1 then return "Professions", true, not MOCK.skillsCollapsed, 0, 0, 0, 0 end
  if MOCK.skillsCollapsed then return end
  local s = MOCK.skills[i - 1]
  if s then return s.name, false, false, s.rank, 0, 0, s.max, true end
end
-- The crafting window's data (classic calls). MOCK.trade is set up by the scenario that builds
-- the window: { line, rank, max, recipes = { { name, type, numAvailable } }, selected, layout }.
function GetTradeSkillLine()
  local t = MOCK.trade
  if t then return t.line, t.rank, t.max end
  return "UNKNOWN", 0, 0
end
function GetNumTradeSkills() return MOCK.trade and #MOCK.trade.recipes or 0 end
function GetTradeSkillInfo(i)
  local r = MOCK.trade and MOCK.trade.recipes[i]
  if r then return r[1], r[2], r[3], false end
end
function SelectTradeSkill(i)
  local t = MOCK.trade
  if not t then return end
  if type(i) ~= "number" then error("SelectTradeSkill: bad index", 2) end
  t.selected = i -- like the classic client: selects (and fills the details), doesn't scroll the list
  if t.layout then t.layout() end
end
function GetTradeSkillSelectionIndex() return MOCK.trade and MOCK.trade.selected or 0 end

-- A trainer window: MOCK.trainer[i] = { name, skillName, skillLevel, rank =, category =, cost = }
-- (category defaults to "available"); MOCK.tradeskillTrainer = a profession trainer; MOCK.money.
MOCK.trainer = {}
function GetNumTrainerServices() return #MOCK.trainer end
function GetTrainerServiceInfo(i)
  local t = MOCK.trainer[i]
  if t then return t[1], t.rank or "", t.category or "available" end
end
function GetTrainerServiceCost(i)
  local t = MOCK.trainer[i]
  if t then return t.cost or 0 end
end
function IsTradeskillTrainer() return MOCK.tradeskillTrainer or false end
function GetMoney() return MOCK.money or 0 end
function GetTrainerServiceSkillReq(i)
  local t = MOCK.trainer[i]
  if t then return t[2], t[3], true end
end

MOCK.knownSpells = {}
function IsPlayerSpell(id) return MOCK.knownSpells[id] or false end

-- Your target's GUID ("Creature-0-1-2-3-<npcID>-<spawn>"): MOCK.targetGUID.
function UnitGUID(unit) if unit == "target" then return MOCK.targetGUID elseif unit == "npc" then return MOCK.npcGUID end end
-- Health and the target (Journey's close calls and rares): MOCK.health / MOCK.healthMax (player),
-- MOCK.target = { name, hostile, dead, kind = "rare"|"rareelite"|..., tapDenied } (nil = no target),
-- MOCK.wornQuality[slot] for GetInventoryItemQuality.
function UnitHealth(unit) if unit == "player" then return MOCK.health or 100 end return 100 end
function UnitHealthMax(unit) return unit == "player" and (MOCK.healthMax or 100) or 100 end
function UnitCanAttack(a, b) return b == "target" and MOCK.target and MOCK.target.hostile or false end
function UnitIsDead(unit)
  if unit == "softinteract" then return MOCK.softTarget and MOCK.softTarget.dead or false end
  return unit == "target" and MOCK.target and MOCK.target.dead or false
end
function UnitClassification(unit) return unit == "target" and MOCK.target and MOCK.target.kind or "normal" end
function UnitIsTapDenied(unit) return unit == "target" and MOCK.target and MOCK.target.tapDenied or false end
-- MOCK.target.creature / family / level: UnitCreatureType, UnitCreatureFamily, UnitLevel. An open book: MOCK.book = { title, by }.
function UnitCreatureType(unit) return unit == "target" and MOCK.target and MOCK.target.creature or nil end
function UnitCreatureFamily(unit) return unit == "target" and MOCK.target and MOCK.target.family or nil end
function ItemTextGetItem() return MOCK.book and MOCK.book.title end
function ItemTextGetCreator() return MOCK.book and MOCK.book.by end
-- MOCK.target.player / race / class: another player; MOCK.guild (GetGuildInfo), MOCK.bgWinner (0 Horde, 1 Alliance).
function UnitIsPlayer(unit)
  if unit == "softinteract" then return MOCK.softTarget and MOCK.softTarget.player or false end
  if MOCK.units[unit] or MOCK.partyMember(unit) then return true end
  return unit == "target" and MOCK.target and MOCK.target.player or false
end
function GetGuildInfo(unit)
  if MOCK.units[unit] then return MOCK.units[unit].guild end
  if unit == "player" then return MOCK.guild end
end
-- Battleground scores (MOCK.bgScores = { { name, faction (0 Horde / 1 Alliance), class } }) and screenshots.
function GetNumBattlefieldScores() return MOCK.bgScores and #MOCK.bgScores or 0 end
function GetBattlefieldScore(i)
  local r = MOCK.bgScores and MOCK.bgScores[i]
  if r then return r.name, 0, 0, 0, 0, r.faction, "Human", "Warrior", r.class end
end
function Screenshot() MOCK.screenshots = (MOCK.screenshots or 0) + 1 end
-- The unit menus (Menu.ModifyMenu): MOCK.menus[tag] = the callback, MOCK.openMenu(tag, context) runs it on a
-- fake root and returns the buttons made ({ text, fn }).
MOCK.menus = {}
Menu = { ModifyMenu = function(tag, fn) MOCK.menus[tag] = fn end }
function MOCK.openMenu(tag, ctx)
  local made = {}
  local root = { CreateDivider = function() end, CreateTitle = function() end,
    CreateButton = function(_, text, fn) made[#made + 1] = { text = text, fn = fn } end }
  if MOCK.menus[tag] then MOCK.menus[tag](nil, root, ctx) end
  return made
end
function GetBattlefieldWinner() return MOCK.bgWinner end
function GetInventoryItemQuality(unit, slot) return MOCK.wornQuality and MOCK.wornQuality[slot] end
function UnitFactionGroup() return MOCK.faction or "Alliance", MOCK.faction or "Alliance" end
function UnitRace(unit)
  local u = MOCK.units[unit] or MOCK.partyMember(unit)
  if u and u.race then return u.race, u.race end
  if unit == "target" and MOCK.target and MOCK.target.race then return MOCK.target.race, MOCK.target.race end
  local r = MOCK.race or "Human"; return r, r
end
-- includeBank adds MOCK.bank[name] (what the bank holds, as the client remembers it)
MOCK.bank = {}
function GetItemCount(name, includeBank) return (MOCK.bags[name] or 0) + (includeBank and MOCK.bank[name] or 0) end
-- Item cooldowns: MOCK.cooldowns[itemID] = { start, duration } (GetTime seconds).
function GetItemCooldown(id)
  local c = MOCK.cooldowns and MOCK.cooldowns[id]
  if c then return c[1], c[2], 1 end
  return 0, 0, 1
end

-- Bag contents for the disenchanting list and the vendor: MOCK.bagItems = { { name, id, quality, level (required),
-- itemLevel, class = "Armor"|"Weapon"|"Trade Goods", sell (copper each, 0 = no value), count, locked, loaded (false =
-- GetItemInfo not cached yet) } } in bag 0; { empty = true } is an empty slot (a sold item leaves one).
MOCK.bagItems = {}
-- MOCK.reagentBag = { same entries }: Forever's reagent bag, bag 5 (NUM_BAG_SLOTS + 1), like retail.
MOCK.reagentBag = {}
NUM_BAG_SLOTS, NUM_REAGENTBAG_SLOTS, ITEM_INVENTORY_BANK_BAG_OFFSET, NUM_BANKBAGSLOTS = 4, 1, 5, 7
local function bagID(i) return MOCK.bagItems[i].id or (90000 + i) end
local function bagLink(i) return "|cff1eff00|Hitem:" .. bagID(i) .. "::::::::|h[" .. MOCK.bagItems[i].name .. "]|h|r" end
local function reagentID(i) return MOCK.reagentBag[i].id or (95000 + i) end
-- A vendor (MOCK.openMerchant): MOCK.merchant = { items = { { id, name, price, per = 1, stock = -1, maxStack = 20 } },
-- canRepair, repairCost }. Sales land in MOCK.sold ({ id, count }), purchases in MOCK.bought ({ id, n }),
-- a repair in MOCK.repaired; money moves through MOCK.setMoney (PLAYER_MONEY).
MOCK.sold, MOCK.bought = {}, {}
function MOCK.setMoney(copper)
  MOCK.money = copper
  MOCK.event("PLAYER_MONEY")
end
-- MOCK.serverDelay = seconds: money and bought items arrive after a server round trip, like the
-- real client (a sold item leaves the bag at once; its money comes later).
local function fromServer(fn)
  if MOCK.serverDelay then C_Timer.After(MOCK.serverDelay, fn) else fn() end
end
-- Clean Up Bags: MOCK.sorted counts calls; MOCK.openBag(bag, open) shows or hides that bag's
-- ContainerFrameN (bag + 1). SortBags is gone in the minimal client.
-- IsBagOpen is Blizzard Lua, not a C call: on Forever's bags it builds the container frame cache
-- (ContainerFrameUtil_EnumerateContainerFrames), so an add-on calling it taints every bag click
-- ("blocked" when opening a box or using a potion, 2026-12-13). The mock refuses it from addon code.
MOCK.sorted = 0
for i = 1, 13 do
  local f = CreateFrame("Frame", "ContainerFrame" .. i, UIParent)
  f:Hide()
end
function MOCK.openBag(bag, open)
  local f = _G["ContainerFrame" .. (bag + 1)]
  if open then f:Show() else f:Hide() end
end
function IsBagOpen(bag)
  problem("forbidden", "IsBagOpen(" .. tostring(bag) .. ") from addon code: it builds the bag frame cache and taints bag clicks")
  local f = _G["ContainerFrame" .. (bag + 1)]
  return f and f:IsShown() and bag or nil
end
C_Container = {
  SortBags = function() MOCK.sorted = MOCK.sorted + 1 end,
  -- MOCK.bagSlots[bag] = n: an equipped bag 1-4 with n empty slots
  GetContainerNumSlots = function(bag)
    if bag == 5 then return #MOCK.reagentBag end
    return bag == 0 and #MOCK.bagItems or (MOCK.bagSlots and MOCK.bagSlots[bag]) or 0
  end,
  GetContainerItemInfo = function(bag, slot)
    if bag == 5 then
      local it = MOCK.reagentBag[slot]
      if not it or it.empty then return end
      local id = reagentID(slot)
      return { itemID = id, hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[" .. it.name .. "]|h|r",
        stackCount = it.count or 1, quality = it.quality or 1, hasNoValue = it.sell == 0, isLocked = it.locked or false,
        isBound = false }
    end
    local it = bag == 0 and MOCK.bagItems[slot]
    if not it or it.empty then return end
    return { itemID = bagID(slot), hyperlink = bagLink(slot), stackCount = it.count or 1, quality = it.quality,
      hasNoValue = it.noValue or it.sell == 0, isLocked = it.locked or false, isBound = it.bound or false }
  end,
  GetContainerNumFreeSlots = function(bag) return bag == 0 and (MOCK.freeSlots or 20) or 0, 0 end,
  UseContainerItem = function(bag, slot)
    local it = bag == 0 and MOCK.bagItems[slot]
    if not it or it.empty or not (MerchantFrame and MerchantFrame:IsShown()) then return end
    -- MOCK.dropSales = n: the next n sales are dropped (the item stays), like a busy server
    if (MOCK.dropSales or 0) > 0 then MOCK.dropSales = MOCK.dropSales - 1; return end
    table.insert(MOCK.sold, { bagID(slot), it.count or 1 })
    MOCK.bagItems[slot] = { empty = true }
    fromServer(function() MOCK.setMoney((MOCK.money or 0) + (it.sell or 1) * (it.count or 1)) end)
  end,
}
function GetItemInfo(link)
  local name = type(link) == "string" and link:match("%[(.-)%]")
  for _, r in ipairs(MOCK.rewardChoices or {}) do
    if r[1] == name then
      if r[3] == nil then return nil end
      return r[1], link, 2, 20, 15, "Armor", "Mail", 1, "INVTYPE_CHEST", 134400, r[3], 4
    end
  end
  local lists = MOCK.reagentBag[1] and { MOCK.bagItems, MOCK.reagentBag } or { MOCK.bagItems }
  for _, list in ipairs(lists) do for _, it in ipairs(list) do
    if not it.empty and (it.name == name or (it.id and it.id == link)) then
      if it.loaded == false then return nil end
      local classID = ({ Armor = 4, Weapon = 2, Quest = 12 })[it.class] or 7
      return it.name, link, it.quality, it.itemLevel or it.level + 5, it.level, it.class, "", 1, "", 134400,
        it.sell or 1, classID
    end
  end end
end
-- GetPetFoodTypes: MOCK.petDiet = { "Meat", "Fish" } (nil = the client can't say).
function GetPetFoodTypes()
  if MOCK.petDiet then return unpack(MOCK.petDiet) end
end
-- GetItemSpell: a bag item's `spell` ("Food", "Drink", "Refreshment"; MOCK.bagItems), by ID or name.
function GetItemSpell(ref)
  for _, it in ipairs(MOCK.bagItems) do
    if not it.empty and it.spell and (it.id == tonumber(ref) or it.name == ref) then return it.spell, 433 end
  end
end
-- Modern clients (retail, and WoW: Forever by every add-on written for it) read item info through
-- C_Item.GetItemInfo; scenario noGlobalItemInfo drops the old global, the minimal client drops C_Item.
C_Item = { GetItemInfo = GetItemInfo }
-- Equipment fixtures used only by loot scenarios; all existing item readers keep their behavior.
MOCK.lootItems, MOCK.equipped = {}, {}
local beforeLootItemInfo = GetItemInfo
local function lootItem(ref)
  local id=tonumber(tostring(ref):match("item:(%d+)")) or tonumber(ref)
  return MOCK.lootItems[ref] or MOCK.lootItems[id]
end
-- MOCK.itemIDs[name] = id: items the client has cached, found by name (opt-in, like the client's cache)
MOCK.itemIDs = {}
function GetItemInfo(ref)
  local known = type(ref) == "string" and MOCK.itemIDs[ref]
  if known then return ref, "|cffffffff|Hitem:" .. known .. "::::::::|h[" .. ref .. "]|h|r", 1, 5, 0, "Trade Goods", "Cloth", 20, "", 134400, 13, 7 end
  local it=lootItem(ref)
  if not it then return beforeLootItemInfo(ref) end
  if it.loaded==false then return end
  return it.name,tostring(ref),it.quality or 2,it.itemLevel or 20,it.level or 1,"Armor","Cloth",1,it.slot or "INVTYPE_CHEST",134400,0,it.classID or 4,it.subclassID or 1,it.bind
end
-- Equipping from bag 0 (LootEquip.lua): the bag item swaps with what that slot wears; refused in combat.
-- An unbound item with MOCK.lootItems[id].bind == 2 waits for the bind popup: MOCK.confirmBind() answers it.
MOCK.equips = {}
local function equipNow(i, slot)
  local it = MOCK.bagItems[i]
  local old = MOCK.equipped[slot]
  MOCK.equipped[slot] = "item:" .. it.id
  local oldID = old and tonumber(old:match("item:(%d+)"))
  MOCK.bagItems[i] = oldID and { id = oldID, name = (MOCK.lootItems[oldID] or {}).name or "Old item", bound = true } or { empty = true }
  MOCK.equips[#MOCK.equips + 1] = { it.id, slot }
  MOCK.event("PLAYER_EQUIPMENT_CHANGED", slot)
  MOCK.event("BAG_UPDATE_DELAYED")
end
function EquipItemByName(item, slot)
  if MOCK.combat then return end
  local id = tonumber(tostring(item):match("item:(%d+)")) or tonumber(item)
  for i, it in ipairs(MOCK.bagItems) do
    if not it.empty and it.id == id then
      local info = MOCK.lootItems[id] or {}
      slot = slot or 5
      if info.bind == 2 and not it.bound then
        MOCK.bindPending = { i, slot }
        MOCK.event("EQUIP_BIND_CONFIRM", slot)
        return
      end
      return equipNow(i, slot)
    end
  end
end
function MOCK.confirmBind()
  local p = MOCK.bindPending
  MOCK.bindPending = nil
  if p then MOCK.bagItems[p[1]].bound = true; equipNow(p[1], p[2]) end
end
C_Item.GetItemInfo=GetItemInfo
-- C_Item.GetItemCount (Forever's; scenario noGlobalItemCount drops the old global): a name, or an ID
-- the cache knows by MOCK.itemIDs.
local mockItemCount = GetItemCount
function C_Item.GetItemCount(item, includeBank)
  -- a scenario's own GetItemCount (bag fixtures, cooldown tests) keeps answering through C_Item too
  if GetItemCount and GetItemCount ~= mockItemCount then return GetItemCount(item, includeBank) end
  if type(item) == "number" and MOCK.bags[item] == nil and MOCK.bank[item] == nil then
    for name, id in pairs(MOCK.itemIDs) do if id == item then item = name break end end
  end
  if item == nil then return 0 end
  return (MOCK.bags[item] or 0) + (includeBank and MOCK.bank[item] or 0)
end
function GetInventoryItemLink(unit,slot) return MOCK.equipped[slot] end
-- MOCK.durability[slot] = { cur, max }; MOCK.breath = the breath timer's value (ms); both gone in the minimal client
MOCK.durability = {}
function GetInventoryItemDurability(slot)
  local d = MOCK.durability[slot]
  if not d then return nil end
  return d[1], d[2]
end
function GetMirrorTimerProgress(timer) if timer == "BREATH" then return MOCK.breath or 0 end return 0 end
function GetItemStats(ref,output)
  local it=lootItem(ref)
  if not it or it.loaded==false then return end
  if output then for k,v in pairs(it.stats or {}) do output[k]=v end end
  return it.stats or {}
end
C_Item.GetItemStats=GetItemStats
C_TooltipInfo={GetHyperlink=function(ref)
  local it=lootItem(ref)
  if it and it.loaded~=false then
    local lines={{leftText=it.effect or "Plain equipment"}}
    for _,t in ipairs(it.tip or {}) do lines[#lines+1]={leftText=t} end
    return {lines=lines}
  end
end}
-- Your buffs (the Journey's camps): MOCK.buffs = { { name, stacks, exp, id, tip = { "line", ... } } },
-- read by C_UnitAuras.GetBuffDataByIndex and the tooltip by aura instance; gone in the minimal client.
C_UnitAuras={GetBuffDataByIndex=function(unit,i)
  local b=unit=="player" and MOCK.buffs and MOCK.buffs[i]
  if b then return {name=b.name,applications=b.stacks or 0,expirationTime=b.exp or 0,auraInstanceID=b.id or i} end
end}
C_TooltipInfo.GetUnitBuffByAuraInstanceID=function(unit,id)
  for _,b in ipairs(MOCK.buffs or {}) do
    if (b.id or 0)==id then
      local lines={{leftText=b.name}}
      for _,t in ipairs(b.tip or {}) do lines[#lines+1]={leftText=t} end
      return {lines=lines}
    end
  end
end

local function merchantItem(i) return MOCK.merchant and MOCK.merchant.items and MOCK.merchant.items[i] end
function GetMerchantNumItems() return MOCK.merchant and MOCK.merchant.items and #MOCK.merchant.items or 0 end
function GetMerchantItemID(i) local m = merchantItem(i); return m and m.id end
function GetMerchantItemLink(i)
  local m = merchantItem(i)
  return m and ("|cffffffff|Hitem:" .. m.id .. "::::::::|h[" .. m.name .. "]|h|r")
end
function GetMerchantItemInfo(i)
  local m = merchantItem(i)
  if m then return m.name, 134400, m.price, m.per or 1, m.stock or -1, true, true, m.extended or false end
end
function GetMerchantItemMaxStack(i) local m = merchantItem(i); return m and (m.maxStack or 20) end
-- MOCK.buyFails: the game refuses the purchase (full bags): nothing arrives, no money moves.
function BuyMerchantItem(i, n)
  local m = merchantItem(i)
  if not m or MOCK.buyFails then return end
  local per = m.per or 1
  n = n or per
  if m.stock and m.stock ~= -1 then n = math.min(n, m.stock); m.stock = m.stock - n end
  table.insert(MOCK.bought, { m.id, n })
  fromServer(function()
    MOCK.bags[m.id] = (MOCK.bags[m.id] or 0) + n
    MOCK.setMoney((MOCK.money or 0) - math.ceil(n / per) * m.price)
    if MOCK.serverDelay then MOCK.event("BAG_UPDATE_DELAYED") end
  end)
end
function CanMerchantRepair() return MOCK.merchant and MOCK.merchant.canRepair or false end
function GetRepairAllCost()
  local cost = MOCK.merchant and MOCK.merchant.repairCost or 0
  return cost, cost > 0
end
function RepairAllItems()
  local cost = MOCK.merchant and MOCK.merchant.repairCost or 0
  MOCK.repaired = cost
  MOCK.merchant.repairCost = 0
  fromServer(function() MOCK.setMoney((MOCK.money or 0) - cost) end)
end
-- MOCK.merchantLate = s: Forever's order, MERCHANT_SHOW first and the vendor window s seconds
-- later (reference guide B's Forever build waits for it too); closing before then keeps it hidden.
local merchantVisit = 0
function MOCK.openMerchant(m)
  MOCK.merchant = m
  merchantVisit = merchantVisit + 1
  if MOCK.merchantLate and MerchantFrame then
    local visit = merchantVisit
    MOCK.event("MERCHANT_SHOW")
    C_Timer.After(MOCK.merchantLate, function()
      if visit == merchantVisit then MerchantFrame:Show() end
    end)
    return
  end
  if MerchantFrame then MerchantFrame:Show() end
  MOCK.event("MERCHANT_SHOW")
end
function MOCK.closeMerchant()
  merchantVisit = merchantVisit + 1
  if MerchantFrame then MerchantFrame:Hide() end
  MOCK.event("MERCHANT_CLOSED")
end

-- The auction house (MOCK.openAuction / MOCK.closeAuction): MOCK.auctions = { { id, name, count, buyout } }
-- (buyout for the whole stack). C_AuctionHouse answers MOCK.auctionDelay seconds later (default 0.5):
-- ReplicateItems with REPLICATE_ITEM_LIST_UPDATE, SendBrowseQuery with AUCTION_HOUSE_BROWSE_RESULTS_UPDATED
-- (every listing whose name holds the search text; MOCK.browsed records the searches, MOCK.replicated
-- counts full scans). MOCK.sellItem = itemID puts an item in the commodities sell frame; its
-- PriceInput:SetAmount lands in MOCK.auctionPrice. The minimal client has none of it.
MOCK.auctions, MOCK.browsed = {}, {}
AuctionHouseFrame = CreateFrame("Frame", "AuctionHouseFrame", UIParent)
AuctionHouseFrame:SetSize(800, 538)
AuctionHouseFrame:Hide()
-- Blizzard's tabs under it (Buy, Sell, Auctions), each switching SetDisplayMode like the client's;
-- MOCK.displayMode records the last mode.
AuctionHouseFrame.Tabs = {}
function AuctionHouseFrame:SetDisplayMode(mode) MOCK.displayMode = mode end
for i, label in ipairs({ "Buy", "Sell", "Auctions" }) do
  local t = CreateFrame("Button", "AuctionHouseFrame" .. label .. "Tab", AuctionHouseFrame)
  t:SetSize(90, 32)
  t._left, t._top = (i - 1) * 93, 102
  t:SetText(label)
  t:SetScript("OnClick", function() AuctionHouseFrame:SetDisplayMode(label) end)
  AuctionHouseFrame.Tabs[i] = t
end
-- The Auctions page (retail's AuctionsFrame): its Auctions / Bids tabs and Cancel Auction button sit
-- far above the auction house's own level, like the client's (they drew through the Codex panel).
do
  local af = CreateFrame("Frame", nil, AuctionHouseFrame)
  af:SetFrameLevel(510)
  AuctionHouseFrame.AuctionsFrame = af
  for _, key in ipairs({ "AuctionsTab", "BidsTab", "CancelAuctionButton" }) do
    local b = CreateFrame("Button", nil, af)
    b:SetFrameLevel(key == "AuctionsTab" and 640 or 512)
    af[key] = b
  end
end
do
  local sf = CreateFrame("Frame", nil, AuctionHouseFrame)
  AuctionHouseFrame.CommoditiesSellFrame = sf
  sf.PriceInput = { SetAmount = function(_, copper) MOCK.auctionPrice = copper end }
  function sf:GetItem() return MOCK.sellItem and { mockItemID = MOCK.sellItem } or nil end
end
-- The Buy page's search bar: StartSearch records the box's text in MOCK.ahSearched (the Item Book).
do
  local bar = CreateFrame("Frame", nil, AuctionHouseFrame)
  bar.SearchBox = CreateFrame("EditBox", nil, bar)
  function bar:StartSearch() MOCK.ahSearched = MOCK.ahSearched or {}; table.insert(MOCK.ahSearched, self.SearchBox:GetText()) end
  AuctionHouseFrame.SearchBar = bar
end
C_Item.GetItemID = function(loc) return type(loc) == "table" and loc.mockItemID or nil end
local function auctionLater(fn) C_Timer.After(MOCK.auctionDelay or 0.5, fn) end
local function auctionLink(a) return "|cffffffff|Hitem:" .. a.id .. "::::::::|h[" .. a.name .. "]|h|r" end
local browseText, browsePage
C_AuctionHouse = {
  -- MOCK.replicateSilent: the server ignores the scan (throttled: no rows, no event);
  -- MOCK.replicateNoEvent: the rows arrive but REPLICATE_ITEM_LIST_UPDATE doesn't;
  -- MOCK.replicateRows: rows another addon's scan left (GetNumReplicateItems answers before any scan).
  ReplicateItems = function()
    MOCK.replicated = (MOCK.replicated or 0) + 1
    if MOCK.replicateSilent then return end
    auctionLater(function()
      MOCK.replicateRows = true
      if not MOCK.replicateNoEvent then MOCK.event("REPLICATE_ITEM_LIST_UPDATE") end
    end)
  end,
  GetNumReplicateItems = function() return MOCK.replicateRows and #MOCK.auctions or 0 end,
  GetReplicateItemInfo = function(i)
    local a = MOCK.auctions[i + 1]
    if a then return a.name, 134400, a.count or 1, 1, true, 1, "", 0, 0, a.buyout, 0, false, nil, "Seller", "Seller", 0, a.id, true end
  end,
  GetReplicateItemLink = function(i) local a = MOCK.auctions[i + 1]; return a and auctionLink(a) end,
  SendBrowseQuery = function(query)
    if type(query) ~= "table" or type(query.searchString) ~= "string" or type(query.sorts) ~= "table" then
      error("SendBrowseQuery: bad query", 2)
    end
    MOCK.browsed[#MOCK.browsed + 1] = query.searchString
    browseText = query.searchString:lower()
    browsePage = 1
    auctionLater(function() MOCK.event("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED") end)
  end,
  -- MOCK.browsePage = groups per page (nil = all at once); more pages come with
  -- RequestMoreBrowseResults and AUCTION_HOUSE_BROWSE_RESULTS_ADDED (the new slice).
  HasFullBrowseResults = function()
    local all = C_AuctionHouse.browseAll()
    return not MOCK.browsePage or browsePage * MOCK.browsePage >= #all
  end,
  -- MOCK.browseDrop = n: the next n requests for more are dropped (a busy server)
  RequestMoreBrowseResults = function()
    MOCK.moreRequested = (MOCK.moreRequested or 0) + 1
    if C_AuctionHouse.HasFullBrowseResults() then return end
    if (MOCK.browseDrop or 0) > 0 then MOCK.browseDrop = MOCK.browseDrop - 1; return end
    browsePage = browsePage + 1
    local page = browsePage
    auctionLater(function()
      local all, added = C_AuctionHouse.browseAll(), {}
      for i = (page - 1) * MOCK.browsePage + 1, math.min(#all, page * MOCK.browsePage) do added[#added + 1] = all[i] end
      MOCK.event("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", added)
    end)
  end,
  GetBrowseResults = function()
    local all = C_AuctionHouse.browseAll()
    if not MOCK.browsePage then return all end
    local out = {}
    for i = 1, math.min(#all, browsePage * MOCK.browsePage) do out[i] = all[i] end
    return out
  end,
  browseAll = function()
    local byID, out = {}, {}
    for _, a in ipairs(MOCK.auctions) do
      if browseText and a.name:lower():find(browseText, 1, true) then
        local unit = math.floor(a.buyout / (a.count or 1))
        local r = byID[a.id]
        if not r then r = { itemKey = { itemID = a.id, itemSuffix = a.itemSuffix }, minPrice = unit, totalQuantity = 0 }; byID[a.id] = r; out[#out + 1] = r end
        r.minPrice = math.min(r.minPrice, a.browsePrice or unit)
        r.totalQuantity = r.totalQuantity + (a.count or 1)
      end
    end
    return out
  end,
  GetItemKeyInfo = function(key)
    for _, a in ipairs(MOCK.auctions) do if a.id == key.itemID then return { itemName = a.name } end end
  end,
}
-- Posting and buying (protected: only during a click, MOCK.inClick, like the client's hardware
-- events). A bag item or listing with item = true is an item (one auction each), else a commodity.
-- Posts land in MOCK.posted ({ id, qty, unit, kind }), purchases in MOCK.purchases ({ id, qty, total });
-- MOCK.priceBump = copper added to a started commodity purchase's total by the server.
MOCK.posted, MOCK.purchases = {}, {}
local function hardware(name)
  if not MOCK.inClick then problem("hardware", name .. " outside a click") ; error(name .. ": blocked", 2) end
end
local function bagEntry(loc) return type(loc) == "table" and loc.bagID == 0 and MOCK.bagItems[loc.slotIndex] end
ItemLocation = {}
function ItemLocation:CreateFromBagAndSlot(bag, slot)
  local it = bag == 0 and MOCK.bagItems[slot]
  return { bagID = bag, slotIndex = slot, mockItemID = it and (it.id or (90000 + slot)) }
end
Enum = Enum or {}
Enum.ItemCommodityStatus = { Unknown = 0, Item = 1, Commodity = 2 }
local function sortedListings(id, items)
  local out = {}
  for _, a in ipairs(MOCK.auctions) do
    if a.id == id and (a.item and true or false) == items then out[#out + 1] = a end
  end
  table.sort(out, function(x, y) return x.buyout / (x.count or 1) < y.buyout / (y.count or 1) end)
  return out
end
local commodityCart
C_AuctionHouse.GetItemCommodityStatus = function(loc)
  local it = bagEntry(loc)
  if not it then return 0 end
  return it.item and 1 or 2
end
C_AuctionHouse.CalculateCommodityDeposit = function(_, duration, qty) return 3 * duration * qty end
C_AuctionHouse.CalculateItemDeposit = function(_, duration, qty) return 15 * duration * qty end
C_AuctionHouse.PostCommodity = function(loc, duration, qty, unit)
  hardware("PostCommodity")
  local it = bagEntry(loc)
  if not it or it.item or type(unit) ~= "number" or qty < 1 or qty > (it.count or 1) then error("PostCommodity: bad post", 2) end
  table.insert(MOCK.posted, { id = loc.mockItemID, qty = qty, unit = unit, kind = "commodity", duration = duration })
  it.count = (it.count or 1) - qty
  if it.count <= 0 then MOCK.bagItems[loc.slotIndex] = { empty = true } end
  C_Timer.After(0.2, function() MOCK.event("AUCTION_HOUSE_AUCTION_CREATED", #MOCK.posted); MOCK.event("BAG_UPDATE_DELAYED") end)
end
C_AuctionHouse.PostItem = function(loc, duration, qty, bid, buyout)
  hardware("PostItem")
  local it = bagEntry(loc)
  if not it or not it.item or qty ~= 1 or type(buyout) ~= "number" then error("PostItem: bad post", 2) end
  table.insert(MOCK.posted, { id = loc.mockItemID, qty = 1, unit = buyout, kind = "item", duration = duration })
  MOCK.bagItems[loc.slotIndex] = { empty = true }
  C_Timer.After(0.2, function() MOCK.event("AUCTION_HOUSE_AUCTION_CREATED", #MOCK.posted); MOCK.event("BAG_UPDATE_DELAYED") end)
end
C_AuctionHouse.MakeItemKey = function(id) return { itemID = id, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 } end
C_AuctionHouse.SendSearchQuery = function(key, sorts, separate)
  if type(key) ~= "table" or type(key.itemID) ~= "number" or type(sorts) ~= "table" then error("SendSearchQuery: bad query", 2) end
  MOCK.searched = (MOCK.searched or 0) + 1
  MOCK.searchKeys = MOCK.searchKeys or {}
  MOCK.searchKeys[key.itemID] = key
  auctionLater(function()
    if #sortedListings(key.itemID, true) > 0 then MOCK.event("ITEM_SEARCH_RESULTS_UPDATED", key)
    else MOCK.event("COMMODITY_SEARCH_RESULTS_UPDATED", key.itemID) end
  end)
end
C_AuctionHouse.GetNumCommoditySearchResults = function(id) return #sortedListings(id, false) end
C_AuctionHouse.GetCommoditySearchResultInfo = function(id, i)
  local a = sortedListings(id, false)[i]
  if a then return { itemID = id, unitPrice = math.floor(a.buyout / (a.count or 1)), quantity = a.count or 1, containsOwnerItem = a.mine or false, numOwnerItems = a.mine and (a.count or 1) or 0 } end
end
C_AuctionHouse.GetNumItemSearchResults = function(key) return #sortedListings(key.itemID, true) end
C_AuctionHouse.GetItemSearchResultInfo = function(key, i)
  local a = sortedListings(key.itemID, true)[i]
  if a then a.auctionID = a.auctionID or (key.itemID * 100 + i) end
  if a then return { itemKey = key, auctionID = a.auctionID, buyoutAmount = a.buyout, quantity = a.resultQuantity or a.count or 1, containsOwnerItem = a.mine or false } end
end
C_AuctionHouse.StartCommoditiesPurchase = function(id, qty)
  local total, left = 0, qty
  for _, a in ipairs(sortedListings(id, false)) do
    if left <= 0 then break end
    local n = math.min(left, a.count or 1)
    total, left = total + math.floor(a.buyout / (a.count or 1)) * n, left - n
  end
  if left > 0 then auctionLater(function() MOCK.event("COMMODITY_PRICE_UNAVAILABLE") end); return end
  total = total + (MOCK.priceBump or 0)
  commodityCart = { id = id, qty = qty, total = total }
  auctionLater(function() MOCK.event("COMMODITY_PRICE_UPDATED", math.floor(total / qty), total) end)
end
C_AuctionHouse.CancelCommoditiesPurchase = function() commodityCart = nil; MOCK.cancelledPurchase = true end
C_AuctionHouse.ConfirmCommoditiesPurchase = function(id, qty)
  hardware("ConfirmCommoditiesPurchase")
  if not commodityCart or commodityCart.id ~= id or commodityCart.qty ~= qty then error("ConfirmCommoditiesPurchase: nothing started", 2) end
  local cart = commodityCart
  commodityCart = nil
  auctionLater(function()
    table.insert(MOCK.purchases, { id = id, qty = qty, total = cart.total })
    MOCK.money = (MOCK.money or 0) - cart.total
    MOCK.event("COMMODITY_PURCHASE_SUCCEEDED")
  end)
end
C_AuctionHouse.PlaceBid = function(auctionID, amount)
  hardware("PlaceBid")
  for i, a in ipairs(MOCK.auctions) do
    if a.item and a.auctionID == auctionID then
      if MOCK.itemPurchaseGone then
        table.remove(MOCK.auctions, i)
        return
      end
      local settle = function()
        table.insert(MOCK.purchases, { id = a.id, qty = a.count or 1, total = amount, auction = auctionID })
        MOCK.money = (MOCK.money or 0) - amount
        for j, x in ipairs(MOCK.auctions) do
          if x == a then table.remove(MOCK.auctions, j); break end
        end
        MOCK.event("AUCTION_HOUSE_PURCHASE_COMPLETED", auctionID)
        MOCK.event("PLAYER_MONEY")
      end
      if MOCK.asyncItemBuy then auctionLater(settle) else settle() end
      return
    end
  end
  error("PlaceBid: no such auction", 2)
end
-- Your auctions: listings with mine = true (OWNED_AUCTIONS_UPDATED after QueryOwnedAuctions);
-- CancelAuction (protected) removes one and records MOCK.cancelled.
C_AuctionHouse.QueryOwnedAuctions = function(sorts)
  if type(sorts) ~= "table" then error("QueryOwnedAuctions: sorts expected", 2) end
  auctionLater(function() MOCK.event("OWNED_AUCTIONS_UPDATED") end)
end
local function owned()
  local out = {}
  for _, a in ipairs(MOCK.auctions) do if a.mine then out[#out + 1] = a end end
  return out
end
C_AuctionHouse.GetNumOwnedAuctions = function() return #owned() end
C_AuctionHouse.GetOwnedAuctionInfo = function(i)
  local a = owned()[i]
  if not a then return end
  a.auctionID = a.auctionID or (a.id * 100 + 50 + i)
  return { auctionID = a.auctionID, itemKey = { itemID = a.id }, itemLink = auctionLink(a), status = a.sold and 1 or 0,
    quantity = a.count or 1, timeLeftSeconds = 3600, buyoutAmount = math.floor(a.buyout / (a.count or 1)) }
end
C_AuctionHouse.CancelAuction = function(auctionID)
  hardware("CancelAuction")
  for i, a in ipairs(MOCK.auctions) do
    if a.mine and a.auctionID == auctionID then
      table.remove(MOCK.auctions, i)
      MOCK.cancelled = (MOCK.cancelled or 0) + 1
      auctionLater(function() MOCK.event("AUCTION_CANCELED", auctionID) end)
      return
    end
  end
  error("CancelAuction: not yours", 2)
end
function GetRealmName() return "Mockrealm" end
-- The mailbox: MOCK.inbox = { { sender, subject, money, daysLeft, invoice = { type, item, buyer, bid,
-- buyout, deposit, cut, count } } } (an auction house invoice); gone in the minimal client.
MOCK.inbox = {}
-- WoW: Forever keeps the old name (GetNumInboxItems is nil there)
function GetInboxNumItems() return #MOCK.inbox, #MOCK.inbox end
function GetInboxHeaderInfo(i)
  local m = MOCK.inbox[i]
  if not m then return end
  local n = 0
  for _ in pairs(m.items or {}) do n = n + 1 end
  return nil, nil, m.sender, m.subject, m.money or 0, m.cod or 0, m.daysLeft or 30, n, false, false, false, m.canReply or false, m.gm or false
end
-- Mail with attachments: m.items = { { id, name, count } }, m.cod (Cash on Delivery copper), m.gm;
-- MOCK.freeSlots = free bag slots (nil = plenty); MOCK.mailDelay = the server's answer (default 0.1 s);
-- an auction house mail (m.auction, or an invoice) is deleted once empty, like the client's.
-- MOCK.mailTaken = { { kind, id, n } }; MOCK.mailRefuse[id] = the server never gives that item.
function GetInboxItem(i, a)
  local it = MOCK.inbox[i] and MOCK.inbox[i].items and MOCK.inbox[i].items[a]
  if not it then return end
  return it.name, it.id, 134400, it.count or 1, 2, true
end
function GetInboxItemLink(i, a)
  local it = MOCK.inbox[i] and MOCK.inbox[i].items and MOCK.inbox[i].items[a]
  if not it then return end
  return "|cff1eff00|Hitem:" .. it.id .. "::::::::|h[" .. it.name .. "]|h|r"
end
-- MOCK.sendMail = { { id, name, count } }: what is attached; MAIL_SEND_SUCCESS / MAIL_FAILED are fired by the test.
function SendMail(to) MOCK.mailedTo = to end
function GetSendMailCOD() return MOCK.sendCOD or 0 end
function GetSendMailItem(i)
  local it = MOCK.sendMail and MOCK.sendMail[i]
  if it then return it.name, it.id, 134400, it.count or 1, 1 end
end
function GetSendMailItemLink(i)
  local it = MOCK.sendMail and MOCK.sendMail[i]
  return it and "|cnIQ1:|Hitem:" .. it.id .. "::::::::|h[" .. it.name .. "]|h|r" or nil
end
local function mailLater(fn)
  C_Timer.After(MOCK.mailDelay or 0.1, function()
    fn()
    MOCK.event("MAIL_INBOX_UPDATE")
  end)
end
local function mailEmpty(m)
  if (m.money or 0) > 0 then return false end
  for _ in pairs(m.items or {}) do return false end
  return true
end
local function mailGone(m)
  if (m.auction or m.invoice) and mailEmpty(m) then
    for k, v in ipairs(MOCK.inbox) do if v == m then table.remove(MOCK.inbox, k); break end end
  end
end
function TakeInboxMoney(i)
  local m = MOCK.inbox[i]
  if not m or (m.money or 0) <= 0 then return end
  MOCK.mailTaken = MOCK.mailTaken or {}
  mailLater(function()
    table.insert(MOCK.mailTaken, { "money", nil, m.money })
    MOCK.setMoney((MOCK.money or 0) + m.money)
    m.money = 0
    mailGone(m)
  end)
end
function TakeInboxItem(i, a)
  local m = MOCK.inbox[i]
  local it = m and m.items and m.items[a]
  if not it then return end
  MOCK.mailTaken = MOCK.mailTaken or {}
  if (MOCK.mailRefuse and MOCK.mailRefuse[it.id]) then return end
  if MOCK.freeSlots and MOCK.freeSlots <= 0 then
    C_Timer.After(0.05, function() MOCK.event("UI_ERROR_MESSAGE", 3, "Inventory is full.") end)
    return
  end
  mailLater(function()
    if m.items[a] ~= it then return end
    table.insert(MOCK.mailTaken, { "item", it.id, it.count or 1 })
    if MOCK.freeSlots then MOCK.freeSlots = MOCK.freeSlots - 1 end
    -- the client packs the attachments: later slots keep their numbers (a gap stays)
    m.items[a] = nil
    mailGone(m)
  end)
end
function MOCK.openMail(list)
  MOCK.inbox = list or MOCK.inbox
  if MailFrame then MailFrame:Show() end
  MOCK.event("MAIL_SHOW")
  MOCK.event("MAIL_INBOX_UPDATE")
end
function MOCK.closeMail()
  if MailFrame then MailFrame:Hide() end
  MOCK.event("MAIL_CLOSED")
end
MailFrame = CreateFrame("Frame", "MailFrame", UIParent)
MailFrame:SetSize(384, 512)
MailFrame:Hide()
function GetInboxInvoiceInfo(i)
  local v = MOCK.inbox[i] and MOCK.inbox[i].invoice
  if not v then return end
  return v.type, v.item, v.buyer, v.bid, v.buyout, v.deposit, v.cut, 0, 0, 0, v.count
end
-- The client's decompressor (Python's zlib here, tests/run.py).
C_EncodingUtil = { DecompressString = function(text, method) return PYTHON_INFLATE(text, method) end }
-- A millisecond clock, like the client's (the full scan reads rows within a time budget).
function debugprofilestop() return os.clock() * 1000 end
-- Blizzard's tab helpers: they write state onto the tab (the Codex must leave the auction house's
-- own tabs alone with the controller UI on).
function PanelTemplates_SelectTab(tab) tab._selectedState = "selected" end
function PanelTemplates_DeselectTab(tab) tab._selectedState = "deselected" end

function MOCK.openAuction()
  AuctionHouseFrame:Show()
  MOCK.event("AUCTION_HOUSE_SHOW")
end
function MOCK.closeAuction()
  AuctionHouseFrame:Hide()
  MOCK.event("AUCTION_HOUSE_CLOSED")
end

-- Forever's controller UI (Blizzard_GamepadSharedUtility / Blizzard_GamepadSmartNavigation):
-- MOCK.gamepadUI = its controller UI is on, MOCK.gamepad = the controller is in use,
-- MOCK.padRefuse = FrameShown errors, MOCK.padNoFocus = the focus never lands on a frame.
MOCK.padHidden, MOCK.padRefreshed = {}, {}
InputUtil = { IsGamepadUIEnabled = function() return MOCK.gamepadUI == true end }
function IsUsingGamepad() return MOCK.gamepad == true end
GamepadMode = { FrameControlsManager = { shown = {} } }
GamepadMode.FrameControlsManager.shownFrames = GamepadMode.FrameControlsManager.shown -- Blizzard's name
-- Like Blizzard's: a window that isn't a popup focuses the interface when the interface isn't focused;
-- shouldFocus false adds it without moving the focus; hiding the focused window focuses the first one
-- left, and the last one leaving unfocuses the interface. MOCK.padFocusUI() = the Focus Interface button.
function GamepadMode.FrameControlsManager:FrameShown(f, popup, shouldFocus)
  if MOCK.combat then problem("gamepad", "FrameShown in combat") end
  if MOCK.padRefuse then error("refused", 2) end
  if not InputUtil.IsGamepadUIEnabled() then return false end
  for _, x in ipairs(self.shown) do if x == f then return false end end
  table.insert(self.shown, f)
  f._padPopup = popup
  MOCK.padJoins = (MOCK.padJoins or 0) + 1
  -- were the tooltip-only pieces already out of the focus when the window joined?
  local marked = true
  for _, b in ipairs(MOCK.buttons(f)) do
    if b:IsShown() and b.padSkip and not b._padIgnored then marked = false end
  end
  MOCK.padMarksAtJoin = marked
  if shouldFocus == nil then shouldFocus = true end
  if not self.isUIFocused and not popup then self.isUIFocused = true end
  MOCK.padDepth = (MOCK.padDepth or 0) + 1
  MOCK.padMaxDepth = math.max(MOCK.padMaxDepth or 0, MOCK.padDepth)
  if self.isUIFocused and shouldFocus then
    self.focusedFrame = f
    SmartNavigation.bindingActive = true
    SmartNavigation:Show()
    if f.FocusGamepad then f.FocusGamepad(f) end
  end
  MOCK.padDepth = MOCK.padDepth - 1
  if not self.focusedFrame then self.focusedFrame = f end
  SmartNavigation:SelectTopLeftButton()
  return true
end
function GamepadMode.FrameControlsManager:GetActiveFrame() return self.focusedFrame end
function GamepadMode.FrameControlsManager:FrameHidden(f)
  if MOCK.combat then problem("gamepad", "FrameHidden in combat") end
  for i = #self.shown, 1, -1 do if self.shown[i] == f then table.remove(self.shown, i) end end
  MOCK.padHidden[f] = true
  MOCK.padDepth = (MOCK.padDepth or 0) + 1
  MOCK.padMaxDepth = math.max(MOCK.padMaxDepth or 0, MOCK.padDepth)
  if self.focusedFrame == f then
    self.focusedFrame = self.shown[1]
    if self.focusedFrame and self.isUIFocused and self.focusedFrame.FocusGamepad then self.focusedFrame.FocusGamepad(self.focusedFrame) end
  end
  MOCK.padDepth = MOCK.padDepth - 1
  if #self.shown == 0 then
    self.isUIFocused, self.focusedFrame = false, nil
    -- Blizzard's navigation turns its binding off as it hides (SmartNavigation:OnHide)
    SmartNavigation:Hide()
    SmartNavigation.bindingActive = false
  end
  SmartNavigation:SelectTopLeftButton()
end
function MOCK.padFocusUI()
  local m = GamepadMode.FrameControlsManager
  if #m.shown == 0 then return false end
  m.isUIFocused = true
  m.focusedFrame = m.focusedFrame or m.shown[1]
  SmartNavigation:SelectTopLeftButton()
  return true
end
-- B on the focused window: its SmartNavigationCloseHandler, else its CloseButton.
function MOCK.padBack()
  local f = GamepadMode.FrameControlsManager.focusedFrame
  if f and f.SmartNavigationCloseHandler then return f.SmartNavigationCloseHandler(f) end
end
SmartNavigation = CreateFrame("Frame", "SmartNavigation", UIParent)
SmartNavigation:Hide()
function SmartNavigation:RefreshButtonGroups(p)
  if MOCK.combat then problem("gamepad", "RefreshButtonGroups in combat") end
  table.insert(MOCK.padRefreshed, p)
end
function SmartNavigation:SetScrollFrameForFrame(p, s) p._padScroll = s end
function SmartNavigation:RemovePanelInfo(p)
  if MOCK.combat then problem("gamepad", "RemovePanelInfo in combat") end
  p._padPanelRemoved = true
end
-- The focused piece: picked when a window joins, or by SelectTopLeftButton (the first shown,
-- not ignored Button of the active window); a redraw can leave it on a hidden or reused widget.
function SmartNavigation:SelectTopLeftButton()
  local m = GamepadMode and GamepadMode.FrameControlsManager
  local shown = m and m.shown or {}
  local panel = m and m.focusedFrame or shown[#shown]
  local function first(f)
    for _, k in ipairs(f._children or {}) do
      if k:IsShown() and not k._padIgnored then
        if k._type == "Button" or k._type == "CheckButton" then return k end
        local found = first(k)
        if found then return found end
      end
    end
  end
  self._current = panel and first(panel) or nil
end
function SmartNavigation:GetCurrentButton()
  if MOCK.padNoFocus then return nil end
  return self._current
end
-- How far the first scroll frame inside f is scrolled.
function MOCK.scrollOf(f)
  for _, k in ipairs(f._children or {}) do
    if k._type == "ScrollFrame" then return k._scroll or 0 end
    local v = MOCK.scrollOf(k)
    if v then return v end
  end
end
function SmartNavigation_MarkFrameIgnored(f) f._padIgnored = true end
function SmartNavigation_ClearIgnoreStatus(f) f._padIgnored = nil end

-- Forever's addon compartment (the addons button under the clock): RegisterAddon({ text, icon,
-- func(data, menuInputData), funcOnEnter(button), funcOnLeave(button) }).
AddonCompartmentFrame = CreateFrame("Frame", "AddonCompartmentFrame", UIParent)
AddonCompartmentFrame.registeredAddons = {}
function AddonCompartmentFrame:RegisterAddon(data)
  if type(data) ~= "table" or type(data.text) ~= "string" then error("RegisterAddon: needs a table with text", 2) end
  ascii(data.text, "AddonCompartmentFrame:RegisterAddon")
  table.insert(self.registeredAddons, data)
end

function hooksecurefunc(a, b, c)
  local tbl, name, fn = _G, a, b
  if type(a) == "table" then tbl, name, fn = a, b, c end
  local old = tbl[name]
  if type(old) ~= "function" then error("hooksecurefunc: " .. tostring(name) .. " is not a function", 2) end
  tbl[name] = function(...)
    local r = { old(...) }
    fn(...)
    return unpack(r)
  end
end

function EnumerateFrames(f)
  MOCK.enumerated = (MOCK.enumerated or 0) + 1
  if not f then return MOCK.frames[1] end
  return MOCK.frames[(f._idx or #MOCK.frames) + 1]
end

C_Timer = {}
local function addTimer(sec, fn, ticker, iterations)
  if type(fn) ~= "function" then error("C_Timer: callback must be a function", 3) end
  local t = { at = MOCK.time + sec, fn = fn, every = ticker and sec or nil, left = iterations }
  t.Cancel = function(self) self.cancelled = true end
  t.IsCancelled = function(self) return self.cancelled end
  MOCK.timers[#MOCK.timers + 1] = t
  return t
end
function C_Timer.After(sec, fn) addTimer(sec, fn) end
function C_Timer.NewTimer(sec, fn) return addTimer(sec, fn) end
function C_Timer.NewTicker(sec, fn, n) return addTimer(sec, fn, true, n) end

-- Macros (Classic limits: 120 account, 18 character)
MAX_ACCOUNT_MACROS, MAX_CHARACTER_MACROS = 120, 18
local function checkMacro(name, body)
  if type(name) ~= "string" or #name > 16 then problem("macro", "name too long: " .. tostring(name)) end
  if type(body) ~= "string" or select(2, body:gsub("[^\128-\191]", "")) > 255 then problem("macro", "body over 255 chars in " .. tostring(name) .. " (" .. #tostring(body) .. ")") end
  ascii(body, "macro body " .. tostring(name))
end
local function countMacros()
  local g, c = 0, 0
  for _, m in ipairs(MOCK.macros) do if m.perChar then c = c + 1 else g = g + 1 end end
  return g, c
end
GetNumMacros = countMacros
function GetMacroIndexByName(name)
  for i, m in ipairs(MOCK.macros) do if m.name == name then return i end end
  return 0
end
function GetMacroInfo(i)
  local m = MOCK.macros[i]
  if m then return m.name, m.icon, m.body end
end
function CreateMacro(name, icon, body, perChar)
  if MOCK.combat then error("CreateMacro: protected in combat", 2) end
  checkMacro(name, body)
  local _, c = countMacros()
  if perChar and c >= (MOCK.charMacroSlots or MAX_CHARACTER_MACROS) then error("You have too many macros", 2) end
  MOCK.macros[#MOCK.macros + 1] = { name = name, icon = icon, body = body, perChar = perChar }
  return #MOCK.macros
end
function EditMacro(i, name, icon, body)
  if MOCK.combat then error("EditMacro: protected in combat", 2) end
  local m = MOCK.macros[i]
  if not m then error("EditMacro: bad index", 2) end
  checkMacro(name or m.name, body or m.body)
  m.name, m.icon, m.body = name or m.name, icon or m.icon, body or m.body
  return i
end
function DeleteMacro(i)
  if MOCK.combat then error("DeleteMacro: protected in combat", 2) end
  if type(i) == "string" then i = GetMacroIndexByName(i) end
  if not MOCK.macros[i] then error("DeleteMacro: bad index", 2) end
  table.remove(MOCK.macros, i)
  MOCK.deletedMacros = (MOCK.deletedMacros or 0) + 1
  -- like the client, buttons follow the macros: the deleted one's buttons empty, later ones move down
  for slot, a in pairs(MOCK.actions or {}) do
    if a[1] == "macro" then
      if a[2] == i then MOCK.actions[slot] = nil elseif a[2] > i then a[2] = a[2] - 1 end
    end
  end
end

-- Action bars: MOCK.actions[slot] = { "macro"/"spell"/"item", id }, the item on the cursor (MOCK.held; MOCK.cursor is the mouse), key bindings
-- (MOCK.bindings[key] = command; SetBindingMacro stores "MACRO <name>"), the controller's storage
-- (C_GamepadUI, first slot MOCK.padFirst; gone in the minimal client with SetBindingMacro) and forms
-- (MOCK.form = { index, spellID }, MOCK.stanceFirst = its controller bar's first slot). PlaceAction errors in combat.
MOCK.actions, MOCK.bindings, MOCK.padFirst = {}, {}, 1001
MOCK.bindingsSaved = 0
function ClearCursor() MOCK.held = nil end
function GetCursorInfo() if MOCK.held then return MOCK.held[1], MOCK.held[2] end end
function PickupMacro(i)
  if type(i) == "string" then i = GetMacroIndexByName(i) end
  if MOCK.macros[i] then MOCK.held = { "macro", i } end
end
function PickupSpell(id) MOCK.held = { "spell", id } end
function PickupItem(id) MOCK.held = { "item", id } end
function PickupAction(slot)
  local old = MOCK.actions[slot]
  MOCK.actions[slot] = nil
  MOCK.held = old and { old[1], old[2] } or nil
end
function PlaceAction(slot)
  if MOCK.combat then error("PlaceAction: can't change action bars in combat", 2) end
  if not MOCK.held then return end
  local old = MOCK.actions[slot]
  MOCK.actions[slot] = { MOCK.held[1], MOCK.held[2] }
  MOCK.held = old and { old[1], old[2] } or nil
end
function GetActionInfo(slot)
  local a = MOCK.actions[slot]
  if a then return a[1], a[2] end
end
function GetActionText(slot)
  local a = MOCK.actions[slot]
  if a and a[1] == "macro" and MOCK.macros[a[2]] then return MOCK.macros[a[2]].name end
end
local DEFAULT_KEYS = { ["1"] = "ACTIONBUTTON1", ["2"] = "ACTIONBUTTON2", ["3"] = "ACTIONBUTTON3", ["4"] = "ACTIONBUTTON4",
  ["5"] = "ACTIONBUTTON5", ["6"] = "ACTIONBUTTON6", ["Q"] = "STRAFELEFT", ["E"] = "STRAFERIGHT", ["R"] = "REPLY",
  ["SHIFT-1"] = "MULTIACTIONBAR1BUTTON1", ["SHIFT-2"] = "MULTIACTIONBAR1BUTTON2", ["SHIFT-4"] = "MULTIACTIONBAR1BUTTON4" }
function GetBindingAction(key)
  local b = MOCK.bindings[key]
  if b == nil then b = DEFAULT_KEYS[key] end
  return b or ""
end
function SetBinding(key, command)
  if MOCK.combat then error("SetBinding: protected in combat", 2) end
  MOCK.bindings[key] = command or false
  return true
end
function SetBindingMacro(key, name)
  if MOCK.combat then error("SetBindingMacro: protected in combat", 2) end
  MOCK.bindings[key] = "MACRO " .. tostring(name)
  return true
end
function GetCurrentBindingSet() return 2 end
function SaveBindings(which) MOCK.bindingsSaved = MOCK.bindingsSaved + 1 end
function GetShapeshiftForm() return MOCK.form and MOCK.form[1] or 0 end
function GetNumShapeshiftForms() return MOCK.numForms or 0 end
function GetShapeshiftFormInfo(i)
  if MOCK.form and MOCK.form[1] == i then return 136116, true, true, MOCK.form[2] end
end
C_GamepadUI = {
  GetFirstGamepadActionStorageSlotIndex = function() return MOCK.padFirst end,
  GetFirstGamepadActionBarStorageSlotIndexForActiveStance = function() return MOCK.form and MOCK.stanceFirst or nil end,
  IsValidGamepadActionStorageSlotIndex = function(slot) return slot >= MOCK.padFirst and slot < MOCK.padFirst + 84 end,
}

----------------------------------------------------------------------------
-- Driving the client
----------------------------------------------------------------------------

function MOCK.event(name, ...)
  local set, units = MOCK.events[name], MOCK.unitEvents[name]
  if not set and not units then return 0 end
  local list = {}
  for f in pairs(set or {}) do list[#list + 1] = f end
  local unit = ...
  for f, names in pairs(units or {}) do
    for _, u in ipairs(names) do if u == unit then list[#list + 1] = f; break end end
  end
  for _, f in ipairs(list) do fire(f, "OnEvent", name, ...) end
  return #list
end

-- Advance time: timers, OnUpdate scripts and animations, in small steps.
function MOCK.advance(sec, step)
  step = step or 0.05
  local target = MOCK.time + sec
  while MOCK.time < target - 1e-9 do
    local dt = math.min(step, target - MOCK.time)
    MOCK.time = MOCK.time + dt
    -- timers
    local due = {}
    for _, t in ipairs(MOCK.timers) do
      if not t.cancelled and not t.done and t.at <= MOCK.time + 1e-9 then due[#due + 1] = t end
    end
    for _, t in ipairs(due) do
      if t.every then
        t.at = t.at + t.every
        if t.left then t.left = t.left - 1; if t.left <= 0 then t.done = true end end
        t.fn(t)
      else
        t.done = true
        t.fn()
      end
    end
    local keep = {}
    for _, t in ipairs(MOCK.timers) do if not t.done and not t.cancelled then keep[#keep + 1] = t end end
    MOCK.timers = keep
    -- OnUpdate
    local ups = {}
    for f in pairs(MOCK.updaters) do ups[#ups + 1] = f end
    for _, f in ipairs(ups) do
      if f:IsVisible() and f._scripts.OnUpdate then f._scripts.OnUpdate(f, dt) end
    end
    -- animations
    local playing = {}
    for g in pairs(MOCK.anims) do playing[#playing + 1] = g end
    for _, g in ipairs(playing) do
      if g._playing then
        g._elapsed = g._elapsed + dt
        if not g._loop or g._loop == "NONE" then
          if g._elapsed >= (g._total or 0) then
            g._playing = false
            MOCK.anims[g] = nil
            if g._scripts.OnFinished then g._scripts.OnFinished(g) end
          end
        end
      end
    end
  end
end

-- Every shown button under a frame, in a stable order (depth first).
function MOCK.buttons(root)
  local out = {}
  local function walk(f)
    for _, c in ipairs(f._children) do
      if c._shown then
        if c._type == "Button" or c._type == "CheckButton" then out[#out + 1] = c end
        walk(c)
      end
    end
  end
  walk(root)
  return out
end

-- Visible regions still wearing a font, gradient or rotation from an earlier (pooled) use.
function MOCK.staleUnder(root, where)
  local n = 0
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._shown then
        local why = (r._fontStale and "font") or (r._gradStale and "gradient") or (r._rotStale and "rotation")
        if why then
          n = n + 1
          problem("stale " .. why, (where or "") .. ": " .. tostring(r._text or r._type))
        end
      end
    end
    for _, c in ipairs(f._children) do if c._shown then walk(c) end end
  end
  walk(root)
  return n
end

-- All text currently shown under a frame, joined (for assertions).
function MOCK.textUnder(root)
  local out = {}
  local function walk(f)
    for _, r in ipairs(f._regions) do
      if r._shown and r._text then out[#out + 1] = r._text end
    end
    for _, c in ipairs(f._children) do if c._shown then walk(c) end end
  end
  walk(root)
  return table.concat(out, "\n")
end

-- Simulate a drag on a frame by (dx, dy).
function MOCK.drag(f, dx, dy)
  fire(f, "OnDragStart", "LeftButton")
  local p = f._points[1]
  if p and f._moving then p[4], p[5] = p[4] + dx, p[5] + dy end
  fire(f, "OnDragStop")
end

-- Remove the APIs a careful addon must not rely on.
local OPTIONAL = { "C_GamepadUI", "SetBindingMacro", "C_NamePlate", "SetUnitCursorTexture", "UnitIsGameObject", "UnitIsInInteractRange", "UnitPosition", "GetFactionInfoByID", "Settings", "JoinTemporaryChannel", "GetChannelName", "LeaveChannelByName", "C_Timer", "C_Spell", "GetSpellInfo", "GetNumSpellTabs", "GetSpellTabInfo", "GetSpellBookItemName", "BackdropTemplateMixin", "CLASS_ICON_TCOORDS", "C_Texture", "SetPortraitToTexture",
  "GetPhysicalScreenSize",
  "C_ClassTalents", "C_Traits", "GetBuildInfo", "C_AddOns", "C_AddOnProfiler", "UpdateAddOnMemoryUsage", "GetAddOnMemoryUsage", "GetFileIDFromPath", "EnumerateFrames", "hooksecurefunc",
  "CreateColor", "GetMinimapShape", "PlaySound", "GetMacroInfo", "GetNumMacros", "C_Minimap", "UnitIsDeadOrGhost",
  "UnitHealth", "UnitHealthMax", "UnitClassification", "UnitIsTapDenied", "UnitCreatureType", "UnitCreatureFamily", "ItemTextGetItem", "ItemTextGetCreator", "GetInventoryItemQuality",
  "UnitIsPlayer", "GetGuildInfo", "GetBattlefieldWinner", "IsMounted", "IsResting", "IsFalling",
  "GetProfessions", "GetProfessionInfo", "GetItemCount", "C_Container", "GetItemInfo", "GetItemSpell", "GetPetFoodTypes", "GetQuestLogSpecialItemInfo", "GetItemIcon",
  "GetTradeSkillLine", "GetNumTradeSkills", "GetTradeSkillInfo", "SelectTradeSkill", "GetTradeSkillSelectionIndex",
  "GetNumTrainerServices", "GetTrainerServiceInfo", "GetTrainerServiceSkillReq", "IsPlayerSpell", "AddonCompartmentFrame",
  "InputUtil", "IsUsingGamepad", "GamepadMode", "SmartNavigation", "SmartNavigation_MarkFrameIgnored",
  "SmartNavigation_ClearIgnoreStatus", "UnitIsGhost", "C_DeathInfo", "TakeTaxiNode", "ConfirmBinder", "StaticPopup_Hide",
  "UnitXP", "UnitXPMax", "GetXPExhaustion", "GetQuestLogRewardXP", "GetQuestLogRewardMoney", "GetQuestItemInfo", "GetQuestItemLink",
  "GetTrainerServiceCost", "IsTradeskillTrainer", "GetMoney", "C_SuperTrack", "GetItemCooldown", "OpenWorldMap",
  "IsInGroup", "IsInRaid", "GetNumSubgroupMembers", "UnitIsConnected", "C_ChatInfo", "SendChatMessage", "QuestLogPushQuest", "GetUnitSpeed", "issecretvalue",
  "GetQuestLink", "ChatFrameAddMessageEventFilter", "debugstack", "GetMerchantNumItems", "GetMerchantItemID", "GetMerchantItemLink", "GetMerchantItemInfo",
  "GetMerchantItemMaxStack", "BuyMerchantItem", "CanMerchantRepair", "GetRepairAllCost", "RepairAllItems", "MerchantFrame", "WorldMapFrame", "C_Item",
  "C_AuctionHouse", "AuctionHouseFrame", "GetRealmName", "ItemLocation", "debugprofilestop", "C_EncodingUtil",
  "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "GetInboxItem", "GetInboxItemLink", "SendMail", "GetSendMailCOD", "GetSendMailItem", "GetSendMailItemLink", "TakeInboxMoney",
  "TakeInboxItem", "MailFrame", "Menu", "UnitExists", "UnitIsFriend", "UnitIsVisible", "UnitIsUnit", "GetNumBattlefieldScores",
  "GetBattlefieldScore", "Screenshot", "ChatEdit_InsertLink", "ChatEdit_GetActiveWindow", "GetInventoryItemDurability", "GetMirrorTimerProgress" }

function MOCK.setup(opts)
  MOCK.class = opts.class
  MOCK.minimal = opts.minimal
  if opts.minimal then
    C_Container.SortBags = nil
    C_QuestLog, C_Map, GetPlayerFacing, GetQuestID, GetNumQuestChoices, AcceptQuest, GetQuestReward = nil, nil, nil, nil, nil, nil, nil
    C_MapExplorationInfo = nil
    C_UnitAuras = nil
    UnitOnTaxi, NumTaxiNodes, TaxiNodeName, TaxiNodeGetType = nil, nil, nil, nil
    for _, n in ipairs(OPTIONAL) do _G[n] = nil end
    for _, e in ipairs(MOCK.optionalEvents) do MOCK.knownEvents[e] = nil end
    Texture.SetGradient = nil
    Texture.SetRotation = nil
    Frame.EnableGamePadButton = nil
    Frame.SetPropagateGamePadInput = nil
    Frame.EnableGamePadStick = nil
    Frame.RegisterUnitEvent = nil
    Frame.SetMouseClickEnabled = nil
    Frame.SetMouseMotionEnabled = nil
    Frame.CreateLine = nil
    Frame.SetClipsChildren = nil
    -- an old-style client: no Blizzard button/check templates, no backdrops at all
    Frame.SetBackdrop = nil
    for _, t in ipairs({ "UIPanelButtonTemplate", "UICheckButtonTemplate", "BackdropTemplate" }) do
      MOCK.disabledTemplates[t] = true
    end
  end
  if opts.noArt then
    -- the client has the APIs but none of the Blizzard art files
    for _, p in ipairs(opts.noArt) do MOCK.missingTextures[p:lower()] = true end
    for _, m in ipairs({ "SetSmoothing", "SetScaleFrom", "SetScaleTo" }) do Anim[m] = nil end
    AnimGroup.SetToFinalAlpha = nil
  end
end

-- Globals the addon is allowed to create (everything else is a leaked local).
local ALLOWED_GLOBALS = {
  LevelingCodexCore = true, LevelingCodexDB = true, LevelingCodexCharDB = true, LevelingCodexData = true, SLASH_LEVELINGCODEX1 = true,
  BINDING_HEADER_LEVELINGCODEX = true, BINDING_NAME_LEVELINGCODEX_TOGGLE = true, ["BINDING_NAME_CLICK LevelingCodexQuestItem:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexQuestTarget:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexMailTakeAll:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexRelistNext:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexStepToggle:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexJourneyAdd:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexEquipNow:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexStepFocus:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexStepNext:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexStepBack:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexAHToggle:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexShopBuy:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexSnipeBuy:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexSnipeSkip:LeftButton"] = true,
  ["BINDING_NAME_CLICK LevelingCodexTalentLearn:LeftButton"] = true,
  LevelingCodexQuests = true, LevelingCodexQuestViewer = true, LevelingCodexQuestArrow = true,
  -- made by the test scenarios, not the addon
  PlayerSpellsFrame = true, ClassTalentFrame = true, ToggleTalentFrame_Mock = true,
  ForeverTalentsUI = true, PlayerSpellsFrame_Toggle = true,
  EventToastManagerFrame = true, ForeverLevelUpBanner = true,
  TradeSkillFrame = true, C_TradeSkillUI = true, TradeSkillListScrollFrame = true, FauxScrollFrame_SetOffset = true,
  TradeSkillFrame_Update = true, TRADE_SKILLS_DISPLAYED = true,
  GetNumQuestLogEntries = true, GetQuestLogTitle = true, GetNumQuestLeaderBoards = true,
  GetQuestLogLeaderBoard = true, IsQuestFlaggedCompleted = true,
  Questie = true, Questie_BaseFrame = true, LibQuestieDB = true, EllesmereUI = true,
  Auctionator = true,
}
for i = 1, 8 do ALLOWED_GLOBALS["TradeSkillSkill" .. i] = true; ALLOWED_GLOBALS["TradeSkillReagent" .. i] = true end
ALLOWED_GLOBALS.TradeSkillDetailScrollChildFrame = true
for i = 1, 4 do ALLOWED_GLOBALS["QuestInfoRewardsFrameQuestInfoItem" .. i] = true end
ALLOWED_GLOBALS.QuestInfoRewardsFrame = true
ALLOWED_GLOBALS.ProfessionsFrame = true
ALLOWED_GLOBALS.ClassTrainerFrame = true
ALLOWED_GLOBALS.TaxiFrame = true
for i = 1, 4 do ALLOWED_GLOBALS["TaxiButton" .. i] = true end
ALLOWED_GLOBALS.AuctionHouseFrameStrayTab = true
function MOCK.snapshotGlobals()
  MOCK.globals0 = {}
  for k in pairs(_G) do MOCK.globals0[k] = true end
end
function MOCK.checkGlobals()
  for k in pairs(_G) do
    if not MOCK.globals0[k] and not ALLOWED_GLOBALS[k] and not tostring(k):find("^LevelingCodex") then
      problem("global", "addon created global '" .. tostring(k) .. "'")
    end
  end
end

-- Load one addon file the way the client does: (addonName, addonTable) as varargs.
MOCK.ns = {}
local addonNamespaces = {}
function MOCK.loadFile(path)
  local f, err = loadfile(path)
  if not f then error("compile error: " .. tostring(err), 0) end
  local addon = path:match("/(LevelingCodex_%w+)/[^/]+$") or "LevelingCodex"
  if addon == "LevelingCodex" then return f(addon, MOCK.ns) end
  addonNamespaces[addon] = addonNamespaces[addon] or {}
  return f(addon, addonNamespaces[addon])
end

-- A name in the client's language: English here (tests/localemock.lua puts another language in its place).
function MOCK.tr(s) return s end

-- Run fn and return a traceback string on error (nil on success).
function MOCK.try(fn, ...)
  local args = { n = select("#", ...), ... }
  local ok, err = xpcall(function() return fn(unpack(args, 1, args.n)) end, debug.traceback)
  if not ok then return tostring(err) end
end
