-- My Codex Tab: an example of Leveling Codex's add-on API (ADDON_API.md). It adds a tab to the
-- /codex window that counts the money you gain this session, writes a Journey moment the first time
-- you gain 1 gold in one go, and adds a "Lucky Coins" section to the Journey's Trophies page.
local addonName = ...
local api = LevelingCodexAPI
if not api or (api.TAB_API_VERSION or 0) < 1 then return end

local session = { coins = 0, best = 0 }
local view = 1 -- the choice row: 1 = This session, 2 = Best gain

local function money(copper)
  local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
  return g .. "g " .. s .. "s " .. c .. "c"
end

-- The tab: ui is Codex's drawing kit (text, heading, card, icon, button, check, choices, ...).
-- y grows downwards from 0; return how tall you drew.
local ok, why = api.RegisterTab("MyCodexTab", {
  apiVersion = 1,
  title = "Coin Purse",
  icon = "INV_Misc_Coin_02",
  tip = "The money you gained this session.",
  author = "Your name",
  version = "1.0.0",
  draw = function(ui, ctx)
    local y = 0
    y = y + ui.heading("YOUR COINS", y, "Level " .. ctx.level)
    y = y + ui.choices(0, y, 300, { "This session", "Best gain" }, view, function(i)
      view = i
      api.RefreshTab("MyCodexTab")
    end) + 12
    ui.card(0, y, ui.width, 70, "parchment")
    ui.icon("INV_Misc_Coin_02", 14, y + 19, 32, "Coins", "Loot, quest rewards and sales.")
    local figure = view == 1 and session.coins or session.best
    ui.text(money(figure), 60, y + 16, ui.width - 80, "head", "ink")
    ui.text(view == 1 and "gained this session" or "your best single gain", 60, y + 42, ui.width - 80, "small", "inkSoft")
    y = y + 82
    ui.button("Reset", 0, y, 100, function()
      session.coins, session.best = 0, 0
      api.RefreshTab("MyCodexTab")
    end, "Start counting again.")
    return y + 30
  end,
  OnShow = function(ctx) end, -- the tab came into view
  OnHide = function() end, -- it left the screen (another tab, or the window closed)
})
if not ok then print(addonName .. ": " .. why) end

-- The Journey: a source names its kinds of moment once; entries are then one call each.
api.RegisterJourneySource("MyCodexTab", {
  apiVersion = 1,
  title = "Coin Purse",
  icon = "INV_Misc_Coin_02",
  kinds = {
    lucky = { label = "Lucky coins", icon = "INV_Misc_Coin_04", group = "fortunes", keep = true },
  },
})

-- A section on the Trophies page (a column of the book: ink colours, the same kit).
api.RegisterJourneyTrophy("MyCodexTabTrophy", {
  apiVersion = 1,
  title = "LUCKY COINS",
  subtitle = "From My Codex Tab",
  draw = function(col, ctx)
    local entries = api.GetJourneyEntries("MyCodexTab", 3)
    if #entries == 0 then
      return col.text("Gain a gold coin in one go and it is written here.", 10, 0, col.width - 20, "small", "inkSoft") + 4
    end
    local y = 0
    for _, e in ipairs(entries) do
      col.icon("INV_Misc_Coin_04", 10, y, 20, e.text, e.detail)
      col.text(e.text, 38, y + 3, col.width - 48, "small", "ink")
      y = y + 24
    end
    return y
  end,
})

-- Count money gained: PLAYER_MONEY fires on every change; GetMoney says how much you hold.
local last
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
pcall(frame.RegisterEvent, frame, "PLAYER_MONEY") -- pcall anything beyond the core events
frame:SetScript("OnEvent", function(_, event)
  if not GetMoney then return end
  local now = GetMoney()
  if event == "PLAYER_MONEY" and last and now > last then
    local gain = now - last
    session.coins = session.coins + gain
    session.best = math.max(session.best, gain)
    if gain >= 10000 then
      api.AddJourneyEntry("MyCodexTab", {
        kind = "lucky",
        text = "Gained " .. money(gain) .. " in one go",
        detail = "Coin Purse",
        key = "first-gold", -- written once per character
      })
    end
    api.RefreshTab("MyCodexTab")
  end
  last = now
end)
