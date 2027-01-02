-- Init.lua: events and the /codex slash command. Loaded last.
-- /codex          show or hide the guide window (Settings button inside for all options)
-- /codex macros   create or update your macros for your current level
-- /codex test     preview the level-up banner (/codex test 30 for any level)
-- /codex reset    put the banner and window back where they started
-- (still work: /codex pad xbox|ps|switch, /codex banner, /codex quiet, /codex minimap)

local _, ns = ...

-- Were the saved variables there when the client loaded us? (Forever may not load them.)
local hadDB, hadCharDB

local function noteSavedState()
  if hadDB == nil then hadDB = LevelingCodexDB ~= nil end
  if hadCharDB == nil then hadCharDB = LevelingCodexCharDB ~= nil end
end

-- Runs once, at PLAYER_LOGIN (or PLAYER_ENTERING_WORLD if the class wasn't known yet).
local function start()
  if ns.started then return end
  noteSavedState()
  LevelingCodexDB = LevelingCodexDB or {}
  LevelingCodexCharDB = LevelingCodexCharDB or {}
  LevelingCodexDB.v = 1 -- so a table that comes back next session is told apart from a lost one
  ns.skinSupport.register() -- external UI loaded after us after all: its callback comes at once or soon
  ns.useTheme(ns.themeName())
  local localized, token = UnitClass("player")
  if not token then return end -- try again at PLAYER_ENTERING_WORLD
  ns.started = true
  ns.CLASS_NAME = localized
  ns.D = LevelingCodexData and LevelingCodexData[token]
  ns.guidePacks.lock()
  if ns.startQuestGuide then ns.startQuestGuide()
  elseif ns.startJourney or ns.renderMaxLevelPrep then ns.quests.startClient() end
  ns.configureFeatureTabs()
  ns.startOptions()
  local label = ns.D and (ns.D.spec .. " " .. localized .. " guide") or "Leveling Codex"
  ns.say("loaded the " .. label .. ". Type " .. ns.WHITE .. "/codex|r or click the Level 60 badge on your minimap.")
  -- Macros from an earlier session but no saved settings: they didn't load (a known Forever issue).
  if (not hadDB or not hadCharDB) and ns.countOurMacros and ns.countOurMacros() > 0 then
    ns.settingsLost = true
    ns.say("your settings from last time didn't load (a known WoW: Forever issue), so the defaults are in use. Your macros still update.")
  end
  ns.updateMini()
  for _, name in ipairs({
    "startTalentGuide", "startProfessions", "startCraftGuide", "startTrainerGuide",
    "startVendor", "startMailbox", "startBagSort", "startPace", "startStats",
    "startGold", "startCharacters", "startBelongings", "startAuction", "startAuctionTrade", "startAuctionMarket",
    "startAuctionShare", "startAuctionShop", "startCraftProfit", "startAuctionWorth", "startAuctionFarms", "startJourney", "startJourneyDeeds", "startJourneyTales",
    "startJourneyLore", "startJourneyWilds", "startJourneyCompanions", "startJourneySocial",
    "startJourneyQuestLines", "startJourneyDungeons", "startJourneyParty", "startJourneyMirth", "startJourneyHonours", "startJourneyExplore", "startJourneyHolidays", "startJourneyRoadside", "startJourneyBattles", "startJourneyArmoury", "startJourneyLedger", "startJourneyMoments", "startJourneyTrials", "startJourneyBestiary", "startJourneyWonders",
  }) do
    if ns[name] then ns[name]() end
  end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_LEVEL_UP")
-- anything beyond the core events is pcall'd: an unknown event throws and would abort this file
for _, ev in ipairs({ "PLAYER_REGEN_ENABLED", "ADDON_LOADED", "PLAYER_ENTERING_WORLD" }) do
  pcall(events.RegisterEvent, events, ev)
end
if ns.perfWatch then ns.perfWatch(events, "Init.lua") end
events:SetScript("OnEvent", function(_, event, arg1)
  if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
    start()
  elseif event == "PLAYER_LEVEL_UP" then
    local level = tonumber(arg1) or UnitLevel("player")
    if ns.levelUpMessage then ns.levelUpMessage(level) end
    ns.after(0.3, function() ns.showToast(level) end) -- let the game's own display start first
    ns.after(1, function()
      if ns.setupMacros and not ns.db().noAutoMacros then
        ns.setupMacros(true) -- refresh only the macros this addon made, so versions follow your level
      end
      ns.refresh()
    end)
  elseif event == "ADDON_LOADED" then
    local n = tostring(arg1 or "")
    if n == "LevelingCodex" then
      noteSavedState()
    elseif ns.hookTalentToggles and (n:find("Talent") or n:find("PlayerSpells") or n:find("Trait") or n:find("Legacy")) then
      -- the talent UI loads on demand: its toggle functions may only exist now
      ns.hookTalentToggles()
      ns.after(0.5, function() ns.discoverTalentRoots(true) end)
    end
  elseif event == "PLAYER_REGEN_ENABLED" then
    if ns.flushPendingMacros then ns.flushPendingMacros() end
  end
end)

-- The game blocked a Codex call ("LevelingCodex has been blocked from an action only available to
-- the Blizzard UI"). ADDON_ACTION_FORBIDDEN / ADDON_ACTION_BLOCKED name the function: say it once per
-- function a session and keep the last 10 with what was going on (LevelingCodexDB.blocked, /codex debug).
local blockedSaid = {}
local blockedThisSession = setmetatable({}, { __mode = "k" })

-- The events are synchronous: the call stack still holds the blocked call. The lines above the
-- first [C] frame are this recorder itself (try, blockedStack, noteBlocked, the event handler) and are
-- left out; below it come the Codex lines that made the call, or the game's own lines when tainted data
-- led the game's code there. The deepest lines say what started it (a key press, an event), so a long
-- stack keeps its first 14 lines and its last 6.
local function blockedStack()
  local ok, stack = ns.try(debugstack, 2, 40, 12)
  if not ok or type(stack) ~= "string" then return nil, nil end
  local all, below, sawC = {}, {}, false
  for line in stack:gmatch("[^\n]+") do
    line = ns.plain(line)
    if not sawC and line:find("^%s*%[C%]") then sawC = true end
    if sawC then
      all[#all + 1] = line
      local file, num = line:match("LevelingCodex[_%w]*[/\\]([%w_]+%.lua)[^:]*:(%d+)")
      if not file and not line:find("[/\\]tests[/\\]") then
        file, num = line:match("LevelingCodex[_%w]*[/\\][^/\\]+[/\\]([%w_]+%.lua)[^:]*:(%d+)")
      end
      if file and #below < 6 then below[#below + 1] = file .. ":" .. num end
    end
  end
  if #all == 0 then return nil, nil end
  local lines = {}
  for i, line in ipairs(all) do
    if i <= 14 or i > #all - 6 then lines[#lines + 1] = line
    elseif i == 15 then lines[#lines + 1] = "..." end
  end
  return table.concat(lines, "\n"), #below > 0 and table.concat(below, " < ") or nil
end

local function noteBlocked(event, addon, func)
  if addon ~= "LevelingCodex" and not (type(addon) == "string" and addon:match("^LevelingCodex_")) then return end
  func = ns.plain(tostring(func or "?"))
  local stack, where = blockedStack()
  local function yes(fn, ...)
    local ok, v = ns.try(fn, ...)
    return ok and (v == true or v == 1)
  end
  local okTime, stamp = ns.try(date, "%H:%M:%S")
  local track = ns.trackingDebugLines and ns.trackingDebugLines()[1] or ""
  local entry = { event = event, func = func, addon = ns.plain(tostring(addon)), at = okTime and stamp or "?",
    taxi = yes(UnitOnTaxi, "player"), ghost = yes(UnitIsDeadOrGhost, "player"), combat = yes(InCombatLockdown),
    tracking = ns.plain(track:match("last: (.*)$") or ""), where = where, stack = stack }
  local db = ns.db()
  local list = type(db.blocked) == "table" and db.blocked or {}
  blockedThisSession[entry] = true
  table.insert(list, 1, entry)
  while #list > 10 do table.remove(list) end
  db.blocked = list
  local key = func .. (where or "")
  if not blockedSaid[key] then
    blockedSaid[key] = true
    ns.say("the game blocked the Codex" .. (addon ~= "LevelingCodex" and (" (" .. entry.addon .. ")") or "") ..
      " from " .. func .. (where and (" at " .. where) or "") ..
      ". Please report it (/codex debug lists it).")
  end
end

local blockedEvents = CreateFrame("Frame")
for _, ev in ipairs({ "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED" }) do
  pcall(blockedEvents.RegisterEvent, blockedEvents, ev)
end
blockedEvents:SetScript("OnEvent", function(_, event, addon, func) noteBlocked(event, addon, func) end)

local function testBanner(level)
  ns.showToast(level, true, true)
  if PlaySound then pcall(PlaySound, 888) end
end

-- Key binding (Bindings.xml): Esc > Options > Keybindings > AddOns > Leveling Codex.
BINDING_HEADER_LEVELINGCODEX = "Leveling Codex"
BINDING_NAME_LEVELINGCODEX_TOGGLE = "Open or close the Codex"
_G["BINDING_NAME_CLICK LevelingCodexQuestItem:LeftButton"] = "Use the quest guide item"
_G["BINDING_NAME_CLICK LevelingCodexQuestTarget:LeftButton"] = "Target the quest guide NPC"
_G["BINDING_NAME_CLICK LevelingCodexStepToggle:LeftButton"] = "Show or hide the quest step window"
_G["BINDING_NAME_CLICK LevelingCodexMailTakeAll:LeftButton"] = "Take all mail"
_G["BINDING_NAME_CLICK LevelingCodexRelistNext:LeftButton"] = "Relist the next returned auction"
_G["BINDING_NAME_CLICK LevelingCodexJourneyAdd:LeftButton"] = "Add my target to my journey"
_G["BINDING_NAME_CLICK LevelingCodexEquipNow:LeftButton"] = "Equip the suggested upgrade"
_G["BINDING_NAME_CLICK LevelingCodexStepFocus:LeftButton"] = "Controller: move into the quest step window"
_G["BINDING_NAME_CLICK LevelingCodexStepNext:LeftButton"] = "Next quest step"
_G["BINDING_NAME_CLICK LevelingCodexStepBack:LeftButton"] = "Previous quest step"
_G["BINDING_NAME_CLICK LevelingCodexAHToggle:LeftButton"] = "Open or close the Codex auction pages"
_G["BINDING_NAME_CLICK LevelingCodexShopBuy:LeftButton"] = "Buy on the vendor shopping card"
_G["BINDING_NAME_CLICK LevelingCodexSnipeBuy:LeftButton"] = "Buy the sniped auction deal"
_G["BINDING_NAME_CLICK LevelingCodexSnipeSkip:LeftButton"] = "Skip the sniped auction deal"
_G["BINDING_NAME_CLICK LevelingCodexTalentLearn:LeftButton"] = "Learn the planned talents"
function LevelingCodex_Toggle() ns.toggleWindow() end

SLASH_LEVELINGCODEX1 = "/codex"
SlashCmdList.LEVELINGCODEX = function(msg)
  local rawRest = tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", ""):match("^%S*%s*(.-)$") or ""
  msg = string.lower((tostring(msg or ""):gsub("^%s+", ""):gsub("%s+$", "")))
  local cmd, rest = msg:match("^(%S*)%s*(.-)$")
  if not LevelingCodexDB then LevelingCodexDB = {} end
  local db = LevelingCodexDB
  local feature = ({
    macros = "Leveling", bars = "Leveling", test = "Leveling", banner = "Leveling", quiet = "Leveling",
    quests = "QuestGuide", record = "QuestGuide", resync = "QuestGuide", tactics = "QuestGuide", sync = "QuestGuide",
    loot = "Loot", items = "Loot", mail = "Utilities", sort = "Utilities", add = "Journey", camp = "Journey", sign = "Journey",
    way = "Professions", prep = "Prep", shop = "Auction",
    talents = "Leveling", trainer = "Leveling", tips = "Leveling", level = "Leveling",
    journey = "Journey", professions = "Professions", profs = "Professions", stats = "Stats", gold = "Stats",
  })[cmd]
  if feature and ns.moduleAvailable and not ns.moduleAvailable(feature) then
    local key = ({ Leveling = "talents", QuestGuide = "quests", Loot = "loot", Utilities = "helpers",
      Journey = "journey", Professions = "professions", Prep = "prep", Auction = "auction", Stats = "stats" })[feature]
    ns.say("Turn on " .. ns.moduleName(key) .. " in WoW's AddOns list for that.")
    return
  end
  if cmd == "" then
    ns.toggleWindow()
  elseif cmd == "macros" then
    if rest == "tidy" then ns.tidyMacros() else ns.setupMacros(false) end
  elseif cmd == "bars" and ns.macroBars then
    if rest == "undo" then ns.macroBars.undo()
    elseif rest == "keys" then ns.macroBars.bindKeys()
    else ns.macroBars.place(false) end
  elseif cmd == "pad" and ns.PADS[rest] then
    db.pad = rest
    ns.say("showing " .. rest .. " button names.")
    ns.refresh()
  elseif cmd == "test" then
    testBanner(tonumber(rest) or UnitLevel("player"))
  elseif cmd == "banner" then
    db.noToast = not db.noToast
    ns.say("level-up banner " .. (db.noToast and "off." or "on."))
  elseif cmd == "quiet" then
    db.quiet = not db.quiet
    ns.say("level-up messages " .. (db.quiet and "off." or "on."))
  elseif cmd == "minimap" then
    db.noMinimap = not db.noMinimap
    ns.updateMini()
    ns.say("minimap button " .. (db.noMinimap and "hidden." or "shown."))
  elseif cmd == "quests" then
    ns.openTab("quests")
  elseif cmd == "prep" then
    ns.openTab("prep")
  elseif cmd == "loot" then
    ns.loot.open()
  elseif cmd == "record" then
    ns.questRecord(rest)
  elseif cmd == "reset" then
    db.toastPos, db.toastScale = nil, 1
    db.windowPos, db.windowScale = nil, 1
    ns.placeToast()
    ns.placeWindow()
    db.minimapAngle = nil
    ns.updateMini()
    if ns.resetQuestViewerPosition then
      ns.resetQuestViewerPosition()
      db.questArrowPos = nil
      if ns.placeQuestArrow then ns.placeQuestArrow() end
    end
    ns.say("banner, window, step window, arrow and minimap button positions and sizes reset.")
  elseif cmd == "options" or cmd == "config" then
    ns.options.open(rest ~= "" and rawRest or nil)
  elseif cmd == "mail" then
    ns.mailbox.takeAll()
  elseif cmd == "sort" then
    if ns.bagSort then ns.bagSort.slash() end
  elseif cmd == "shop" then
    if ns.auctionShop then ns.auctionShop.slash(rawRest) end
  elseif cmd == "farm" then
    if ns.auctionFarms then ns.auctionFarms.slash(rawRest) end
  elseif cmd == "add" then
    local S = ns.journey.social
    if rawRest ~= "" then
      local ok, why = S.add(rawRest)
      if not ok then ns.say(why) end
    else
      S.addTarget()
    end
  elseif cmd == "tactics" then
    -- the current boss's tactics: /codex tactics = the group's chat, /codex tactics Name = a whisper
    if not ns.postBossTactics then return end
    local ok, why = ns.postBossTactics(nil, rawRest ~= "" and rawRest or nil)
    if not ok and why and rawRest ~= "" then ns.say(why) end
  elseif cmd == "resync" or cmd == "sync" then
    ns.questResync()
  elseif cmd == "camp" then
    for _, line in ipairs(ns.journey.tales.campStatus()) do ns.say(line) end
  elseif cmd == "sign" then
    ns.journey.social.openSign()
  elseif cmd == "way" then
    ns.profShowWay()
  elseif cmd == "find" then
    if ns.services then ns.services.slash(rawRest) else ns.say("the quest guide isn't loaded.") end
  elseif cmd == "holidays" or cmd == "holiday" then
    if ns.holidayNote then ns.holidayNote(true) else ns.say("the quest guide isn't loaded.") end
  elseif cmd == "items" or cmd == "item" then
    if ns.itemBook and ns.itemBook.slash then ns.itemBook.slash(rawRest) else ns.say("the loot module isn't loaded.") end
  elseif cmd == "has" or cmd == "who" then
    if ns.belongings then ns.belongings.slash(rawRest) else ns.say("the stats module isn't loaded.") end
  elseif cmd == "equip" then
    if ns.loot and ns.loot.equip then ns.loot.equip.slash(rest) else ns.say("the loot module isn't loaded.") end
  elseif cmd == "talents" and rest == "learn" then
    ns.talentLearn()
  elseif cmd == "packs" then
    ns.guidePacks.report(ns.say)
  elseif cmd == "tabs" then
    ns.addonAPI.report()
  elseif ns.hasTab and ns.hasTab(({ profs = "professions", settings = "settings", chars = "characters", alts = "characters" })[cmd] or cmd) then
    -- /codex talents, trainer, tips, level, journey, professions, stats, gold, settings: open that tab
    ns.openTab(({ profs = "professions", chars = "characters", alts = "characters" })[cmd] or cmd)
  elseif cmd == "perf" then
    ns.perf.slash(rest)
  elseif cmd == "debug" then
    for _, line in ipairs(ns.debugLines()) do ns.say(line) end
  else
    if cmd ~= "" and cmd ~= "help" and cmd ~= "?" then ns.say("there's no /codex " .. msg .. ". Here is what there is:") end
    for _, line in ipairs({
      "/codex - open or close the Codex. Settings are on its Settings tab and in Esc > Options > AddOns (/codex options).",
      "/codex talents, trainer, tips, quests, journey, professions, loot, prep, stats, gold, characters or settings - open that tab.",
      "/codex talents learn - spend your unspent talent points on your path.",
      "/codex macros - set up your macros; /codex macros tidy - delete old Codex macros your path no longer uses.",
      "/codex bars - make your macros and put each on its controller button and keyboard key; /codex bars keys - bind the other keys; /codex bars undo - put your old buttons back.",
      "/codex resync - find your guide step again from your quest log. /codex tactics [name] - post the boss tactics to your group, or whisper them.",
      "/codex items [water walking] - the Item Book: search every usable item by name or effect; shift-click one to search the auction house.",
      "/codex has [linen cloth] - which of your characters has an item, in bags, bank, mail or on auction.",
      "/codex equip - equip the gear upgrade the Codex suggests from your bags; /codex equip reset - show skipped upgrades again.",
      "/codex find [repair, vendor, innkeeper, mailbox, trainer...] - the arrow leads to the nearest one; /codex find back - back to your step.",
      "/codex holidays - which holidays with a guide are on today (Quests > Guides > Holidays).",
      "/codex way - point the arrow at the trainer or vendor a profession card named. /codex shop [add <name> [count] | clear] - your auction shopping list. /codex farm [stop] - the farm run you're timing.",
      "/codex mail - take all at a mailbox. /codex sort - clean up your bags. /codex add [name], /codex sign, /codex camp - your journey.",
      "/codex minimap, /codex banner, /codex quiet - the minimap button, the level-up banner and chat lines on or off. /codex reset - put the window and banner back.",
      "/codex perf - record hitches while you play; /codex perf again stops it and shows which add-on took the time.",
      "/codex packs, /codex tabs - guide packs and other addons' tabs. /codex test - a test banner. /codex debug - a report for bug reports.",
    }) do ns.say(line) end
  end
end

-- /codex debug: what the Codex can see, to paste into a bug report (all ASCII).
function ns.debugLines()
  local out = { "debug report - include this with a screenshot:" }
  local ok, version, build, _, toc = ns.try(GetBuildInfo)
  out[#out + 1] = "client: " .. (ok and (tostring(version) .. " build " .. tostring(build) .. " interface " .. tostring(toc)) or "unknown")
  local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
  local mok, v = ns.try(meta, "LevelingCodex", "Version")
  out[#out + 1] = "codex: " .. (mok and tostring(v) or "?") .. ", guide: " .. (ns.D and (ns.D.spec .. " " .. tostring(ns.CLASS_NAME)) or "none") ..
    ", level " .. tostring(UnitLevel("player")) .. ", settings " .. (ns.settingsLost and "did NOT load" or "ok")
  -- every Blizzard art file the Codex uses
  local A, have, missing = ns.art, 0, {}
  local roles = {}
  for role in pairs(A.FILES) do roles[#roles + 1] = role end
  table.sort(roles)
  for _, role in ipairs(roles) do
    if A.hasFile(A.FILES[role]) then have = have + 1 else missing[#missing + 1] = role end
  end
  out[#out + 1] = "art files: " .. have .. "/" .. #roles .. " found" ..
    (#missing > 0 and (", missing: " .. table.concat(missing, ", ")) or "")
  local used = A.reportLines()
  if #used > 0 then out[#out + 1] = "art used: " .. table.concat(used, "; ") end
  out[#out + 1] = ns.skinSupport.debugLine()
  out[#out + 1] = ns.names.debugLine()
  out[#out + 1] = "guide packs: " .. #ns.guidePacks.packs() .. " loaded, " .. #ns.guidePacks.rejected() .. " refused"
    .. (ns.guidePacks.lastError and (", last callback error: " .. ns.plain(ns.guidePacks.lastError)) or "")
  for _, line in ipairs(ns.addonAPI.debugLines()) do out[#out + 1] = line end
  for _, line in ipairs(ns.talentDebugLines and ns.talentDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.trackingDebugLines and ns.trackingDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.optionsDebugLines and ns.optionsDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.profDebugLines and ns.profDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.craftDebugLines and ns.craftDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.loot and ns.loot.debugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.trainerDebugLines and ns.trainerDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.classTrainerDebugLines and ns.classTrainerDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.auctionDebugLines and ns.auctionDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.auctionTradeDebugLines and ns.auctionTradeDebugLines() or {}) do out[#out + 1] = line end
  if ns.auctionMarketDebugLines then for _, line in ipairs(ns.auctionMarketDebugLines and ns.auctionMarketDebugLines() or {}) do out[#out + 1] = line end end
  if ns.auctionShopDebugLines then for _, line in ipairs(ns.auctionShopDebugLines()) do out[#out + 1] = line end end
  if ns.craftProfitDebugLines then for _, line in ipairs(ns.craftProfitDebugLines()) do out[#out + 1] = line end end
  if ns.auctionWorthDebugLines then for _, line in ipairs(ns.auctionWorthDebugLines()) do out[#out + 1] = line end end
  if ns.belongingsDebugLines then for _, line in ipairs(ns.belongingsDebugLines()) do out[#out + 1] = line end end
  if ns.auctionUpgradesDebugLines then for _, line in ipairs(ns.auctionUpgradesDebugLines()) do out[#out + 1] = line end end
  if ns.auctionCraftDebugLines then for _, line in ipairs(ns.auctionCraftDebugLines()) do out[#out + 1] = line end end
  if ns.auctionFarmsDebugLines then for _, line in ipairs(ns.auctionFarmsDebugLines()) do out[#out + 1] = line end end
  if ns.auctionShareDebugLines then for _, line in ipairs(ns.auctionShareDebugLines and ns.auctionShareDebugLines() or {}) do out[#out + 1] = line end end
  for _, line in ipairs(ns.auctionPanelDebugLines and ns.auctionPanelDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.vendorDebugLines and ns.vendorDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.mailDebugLines and ns.mailDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.bagSortDebugLines and ns.bagSortDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.paceDebugLines and ns.paceDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyDebugLines and ns.journeyDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyDeedsDebugLines and ns.journeyDeedsDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyTalesDebugLines and ns.journeyTalesDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyLoreDebugLines and ns.journeyLoreDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyVoiceDebugLines and ns.journeyVoiceDebugLines() or {}) do out[#out + 1] = line end
  if ns.journeyStoryDebugLines then for _, line in ipairs(ns.journeyStoryDebugLines and ns.journeyStoryDebugLines() or {}) do out[#out + 1] = line end end
  for _, line in ipairs(ns.journeyWildsDebugLines and ns.journeyWildsDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyCompanionsDebugLines and ns.journeyCompanionsDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeySocialDebugLines and ns.journeySocialDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.journeyQuestLinesDebugLines and ns.journeyQuestLinesDebugLines() or {}) do out[#out + 1] = line end
  for _, name in ipairs({ "journeyDungeonsDebugLines", "journeyPartyDebugLines", "journeyOverviewDebugLines", "journeyMirthDebugLines", "journeyHonoursDebugLines", "journeyExploreDebugLines", "journeyHolidaysDebugLines", "journeyRoadsideDebugLines", "journeyBattlesDebugLines", "journeyArmouryDebugLines", "journeyLedgerDebugLines", "journeyMomentsDebugLines", "journeyTrialsDebugLines", "journeyBestiaryDebugLines", "journeyWondersDebugLines", "journeyChronicleDebugLines" }) do
    if ns[name] then for _, line in ipairs(ns[name]() or {}) do out[#out + 1] = line end end
  end
  for _, line in ipairs(ns.questMapDebugLines and ns.questMapDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.questDebugLines and ns.questDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.questSupportDebugLines and ns.questSupportDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.partyDebugLines and ns.partyDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.walkDebugLines and ns.walkDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.travelDebugLines and ns.travelDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.serviceDebugLines and ns.serviceDebugLines() or {}) do out[#out + 1] = line end
  for _, line in ipairs(ns.lootEquipDebugLines and ns.lootEquipDebugLines() or {}) do out[#out + 1] = line end
  for _, b in ipairs(type(ns.db().blocked) == "table" and ns.db().blocked or {}) do
    local label = blockedThisSession[b] and "blocked by the game: " or "blocked by the game (previous session): "
    out[#out + 1] = label .. tostring(b.func) .. " (" .. tostring(b.event) .. (b.addon and (", " .. tostring(b.addon)) or "") .. ") at " .. tostring(b.at) ..
      (b.taxi and ", in flight" or "") .. (b.ghost and ", dead or ghost" or "") .. (b.combat and ", in combat" or "") ..
      ", tracking: " .. tostring(b.tracking) .. (b.where and (", from " .. b.where) or "")
  end
  -- the newest one's call stack (the game's own lines too): which window or button was closing
  local newest = type(ns.db().blocked) == "table" and ns.db().blocked[1]
  if type(newest) == "table" and type(newest.stack) == "string" then
    local n = 0
    for line in newest.stack:gmatch("[^\n]+") do
      n = n + 1
      if n > 22 then break end
      out[#out + 1] = "  stack: " .. line:gsub("Interface[/\\]AddOns[/\\]", ""):gsub("^%s+", "")
    end
  end
  out[#out + 1] = "game level-up display: " .. (ns.builtInLevelUp or "not seen yet") ..
    (ns.builtInSpotY and (", top at y " .. ns.builtInSpotY) or "") ..
    ", banner: " .. (ns.db().toastPos and "moved by you" or (ns.builtInSpotY and "in its spot" or "default spot"))
  for i, line in ipairs(out) do out[i] = ns.plain(line) end
  for _, line in ipairs(ns.gamepad and ns.gamepad.debugLines() or {}) do out[#out + 1] = line end
  return out
end
