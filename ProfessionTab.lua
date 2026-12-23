-- ProfessionTab.lua: the Professions tab of the /codex window. What to do at your skill (the
-- recipe, how many more, materials against your bags, where to learn it), training when it's
-- due, a route estimate and the shopping list. Gathering guides show nodes for your faction,
-- Tailoring the cloth (mob levels and zones), and its shopping list counts bolts as their cloth.

local _, ns = ...
local C, plain = ns.C, ns.plain

local shown        -- profession key on screen (nil = pick one you have)
local pending      -- restore this selection if a temporary read failure clears
local picked = {}  -- key -> { index = step clicked in the route, at = your skill then }
local displayed = {}  -- last rendered reading can differ from the skill-up watcher's
local browse       -- a guide you haven't learned, opened from Other guides (shown as at skill 1)
local grid = false -- the Other guides picker is open
local shopAll = false -- this session: the shopping list counts to 300, not to your cap
local targets = {} -- custom goals for this session
local showCosts = false

local function craftTime(ms)
  local seconds = math.ceil(ms / 1000)
  if seconds < 60 then return seconds .. " sec" end
  local minutes = math.ceil(seconds / 60)
  if minutes < 60 then return minutes .. " min" end
  return math.floor(minutes / 60) .. " h " .. minutes % 60 .. " min"
end

-- A material taken off the shopping list (LevelingCodexDB.shopSkip[name], shared with the Auction Codex's Shopping tab).
local function shopSkipped(name)
  local k = ns.db().shopSkip
  return type(k) == "table" and k[name] and true or false
end

local function routeBudget(ui, y, list, plan)
  local kept = {}
  for _, m in ipairs(list) do if not shopSkipped(m[1]) then kept[#kept + 1] = m end end
  list = kept
  local estimate = ns.profRouteEstimate(list, plan)
  local width = (ui.W - 32) / 4
  local rowHeight = 0
  local function stat(i, label, value, color)
    local x = 24 + (i - 1) * width
    ui.T(label, x, y, width - 16, "label", i == 4 and C.gold or C.dim)
    local h = ui.T(value, x, y + 17, width - 16, "reading", color or C.light)
    rowHeight = math.max(rowHeight, h)
  end
  local function subtotal(amount, missing, total, sign)
    if missing > 0 and missing == total then return "Unpriced" end
    return (amount > 0 and sign or "") .. ns.money(amount) .. (missing > 0 and "*" or "")
  end
  local products = 0
  for _ in pairs(plan.products) do products = products + 1 end
  local expense, income = { 1, 0.68, 0.57 }, C.green
  stat(1, "MATERIALS", subtotal(estimate.cost, estimate.unpriced, #list, "-"), estimate.cost > 0 and expense or nil)
  stat(2, "VENDOR SALES", subtotal(estimate.revenue, estimate.unvalued, products, "+"), estimate.revenue > 0 and income or nil)
  stat(3, "CRAFTING", estimate.untimed and (ns.thousands(estimate.crafts) .. " crafts") or craftTime(estimate.ms))
  local net = estimate.net
  stat(4, "NET BEFORE FEES", net and ((net < 0 and "+" or net > 0 and "-" or "") .. ns.money(math.abs(net))) or "Unpriced",
    net and (net < 0 and income or net > 0 and expense) or nil)
  local gold = C.gold
  ui.rect(16 + 3 * width, y - 5, width, 27 + rowHeight, { gold[1], gold[2], gold[3], 0.08 }, "border")
  ns.art.book.frame(ui, 16 + 3 * width, y - 5, width, 27 + rowHeight, { gold[1], gold[2], gold[3], 0.35 })
  for i = 1, 2 do
    ui.rect(16 + i * width, y, 1, 17 + rowHeight, C.edgeSoft, "border")
  end
  y = y + 28 + rowHeight
  local notes = {}
  if estimate.oldest then notes[#notes + 1] = "Oldest AH price " .. ns.auction.age(estimate.oldest) end
  if estimate.undated then notes[#notes + 1] = "Undated AH prices" end
  if estimate.unpriced > 0 then notes[#notes + 1] = estimate.unpriced .. " material prices missing" end
  if estimate.unvalued > 0 then notes[#notes + 1] = estimate.unvalued .. " vendor values missing" end
  if #notes > 0 then
    y = y + ui.T(table.concat(notes, "  |  "), 24, y, ui.W - 48, "small", C.dim) + 5
  end
  if showCosts then
    local detail = "Materials use saved AH unit prices for the full list. Vendor sales count leftover output. " ..
      "Net excludes trainer fees, tools and recipe purchases."
    if estimate.untimed then detail = detail .. " Some cast times are unavailable."
    else detail = detail .. " Time covers casts only." end
    if estimate.unpriced > 0 or estimate.unvalued > 0 then detail = detail .. " * Priced items only." end
    y = y + ui.T(detail, 24, y, ui.W - 48, "small", C.light) + 5
  end
  return y
end

-- Where to go for a tier or step, for your faction, with the NPC's map spot when the guide knows it.
local function whereLine(key, entry)
  local text, place = ns.profWhereText(key, entry)
  if not place then return plain(entry.where or entry.source or "") end
  -- the guide's own text keeps details a spot can't say (quest steps, limited stock)
  local extra = entry.source and entry.source:match("[,;] ([^,;]*[Ll]imited[^,;]*)$")
  return text .. (extra and (", " .. extra) or "")
end

-- Show the way: the arrow leads to that tier's or step's NPC (nothing when no spot is known).
local function wayButton(ui, key, entry, why, y, x)
  local _, place = ns.profWhereText(key, entry)
  if not place then return 0 end
  local pointing = ns.questErrand and ns.questErrand()
  local on = pointing and pointing.npc == place.name
  ui.btn(on and ("Back to my " .. ns.questErrandBack()) or "Show the way", x or 16, y, 150, function()
    ns.profShowWay(place, why)
    ui.refresh()
  end, on, "Point the arrow at " .. place.name .. " in " .. place.zone .. ".")
  return 30
end

local function choose(key)
  shown, pending, browse, grid = key, nil, nil, false
end

function ns.profTabSkillsChanged(snapshot)
  for key, preview in pairs(picked) do
    local reading = snapshot[key]
    if reading and not (reading.hidden or reading.unavailable) and reading.rank ~= preview.at then
      picked[key] = nil
    end
  end
  for _, key in ipairs(ns.PROF_ORDER) do
    local before, after = displayed[key] or {}, snapshot[key] or {}
    if before.rank ~= after.rank or before.cap ~= after.cap or before.hidden ~= after.hidden
      or before.unavailable ~= after.unavailable then
      ns.refreshProfessionTab(snapshot)
      return
    end
  end
end

function ns.profTabShow(key)
  if ns.profSkill(key) then choose(key) end
end

local function recipeColor(step, skill)
  if skill < step.yellow then return "orange" end
  if skill < math.floor((step.yellow + step.grey) / 2) then return "yellow" end
  if skill < step.grey then return "green" end
  return "grey"
end

local function colorsLine(step)
  local green = math.floor((step.yellow + step.grey) / 2)
  return "Turns yellow at " .. step.yellow .. ", green at " .. green .. " and grey at " .. step.grey .. "."
end

local function have(item) return ns.itemCount(item) end

-- "Blacksmithing, Mining and Tailoring": the guided professions' names.
local function profNames()
  local names = {}
  for _, k in ipairs(ns.PROF_ORDER) do
    if ns.P and ns.P[k] then names[#names + 1] = ns.P[k].name end
  end
  if #names <= 1 then return names[1] or "" end
  return table.concat(names, ", ", 1, #names - 1) .. " and " .. names[#names]
end

-- Which step the Now card shows: one you clicked (until your skill changes), else yours.
local function viewStep(key, P, skill)
  local p = picked[key]
  if p and p.at == skill and P.steps[p.index] then return P.steps[p.index], p.index, true end
  picked[key] = nil
  local s, i = ns.profStep(key, skill or 1)
  return s, i, false
end

local function smeltNamed(P, name)
  for _, s in ipairs(P.smelt or {}) do if s.name == name then return s end end
end

local function smeltLine(P, step)
  local parts = {}
  for _, name in ipairs(step.smelt or {}) do
    local s = smeltNamed(P, name)
    if s and s.grey > s.learn then
      local until_ = s.yellow > s.learn and ("orange until " .. s.yellow) or ("points until " .. s.grey)
      parts[#parts + 1] = s.makes .. " (" .. until_ .. ")"
    end
  end
  if #parts == 0 then return "Mine veins to gain skill in this range." end
  return "Smelting can also give skill points. " .. table.concat(parts, ", ") .. "."
end

----------------------------------------------------------------------------
-- The tab, bound like the Journey and the Quests tab: leather under everything, a spine rail of your
-- professions on the left, dark cards tooled in gold, and the step to do now on a sheet of paper.
-- external UI keeps its own flat cards (the kit falls back to them).
----------------------------------------------------------------------------

local K = ns.art.book.kit
local RAIL_W = 124
local PAGE_X = RAIL_W + 14
local BUY_ICON = "INV_Scroll_03"
local OTHER_ICON = "INV_Misc_Book_09"

-- Whether you know a recipe: true, false, or nil when the client can't say.
local function knows(spell)
  if not (spell and IsPlayerSpell) then return nil end
  local ok, k = pcall(IsPlayerSpell, spell)
  if ok and k ~= nil then return k and true or false end
end

-- Recipes the route needs that a trainer doesn't teach: bought from a vendor, given by a quest or
-- found. Each { step, index, item, learn, kind ("buy"/"quest"/"find"), known (true/false/nil), bags }.
local function recipeBuys(key, P)
  local out = {}
  local function add(entry, index)
    if not entry.item then return end
    local source = (entry.source or ""):lower()
    local kind = source:find("^quest") and "quest" or ((entry.at or source:find("sold by", 1, true) or source:find(" from ", 1, true))
      and "buy" or "find")
    if source:find("drop", 1, true) or source:find("auction house", 1, true) then kind = entry.at and kind or "find" end
    local known = knows(entry.spell)
    out[#out + 1] = { step = entry, index = index, item = entry.item, learn = entry.learn or entry.from or 1, kind = kind,
      known = known, bags = have(entry.item) }
  end
  for i, step in ipairs(P.steps or {}) do add(step, i) end
  for _, part in ipairs(P.parts or {}) do add(part) end
  for _, rod in ipairs(P.rods or {}) do add(rod) end
  table.sort(out, function(a, b) if a.learn ~= b.learn then return a.learn < b.learn end return a.item < b.item end)
  return out
end

-- The picker: every guide you haven't learned as a card (icon, name, where to learn it).
local function pickerPage(V, y, learned, others, hidden, unavailable)
  local W, C = V.W, ns.C
  y = K.header(V, W, #learned > 0 and "OTHER PROFESSION GUIDES" or "PROFESSION GUIDES",
    "Pick a guide to read its route, trainers and shopping list")
  if #learned == 0 and not (hidden or unavailable) then
    y = y + V.T("You haven't learned a profession the Codex has a guide for yet. Open any guide to see where to learn it and what it takes to reach 300.",
      0, y, W, "body", C.dim) + 10
  end
  local per = W >= 600 and 3 or 2
  local cw = math.floor((W - 10 * (per - 1)) / per)
  local ch = 70
  for i, k in ipairs(others) do
    local P = ns.P[k]
    local x, top = ((i - 1) % per) * (cw + 10), y + math.floor((i - 1) / per) * (ch + 10)
    V.box(x, top, cw, ch, C.panel, C.edgeSoft)
    K.seal(V, P.icon, x + 14, top + 15, 32)
    local _, fs = V.T(P.name, x + 58, top + 12, cw - 78, "head", C.light)
    if fs and fs.SetWordWrap then fs:SetWordWrap(false) end
    local kind = P.steps[1].name and "Crafting" or "Gathering"
    -- the trainer line may take two lines: a long one was cut off on a single line
    V.T(kind .. "  |  " .. plain(P.tiers[1].short or P.tiers[1].where or ""), x + 58, top + 34, cw - 78, "small", C.dim)
    V.chev(x + cw - 20, top + 22, 12, C.gold)
    V.hit(x, top, cw, ch, P.name, "Open the " .. P.name .. " guide from skill 1.", function()
      browse, grid = k, false
      ns.ui.refreshTop()
    end, P.name)
  end
  return y + math.ceil(#others / per) * (ch + 10) + 4
end

-- A dark card's top: a seal and a gold label; returns the y for its body.
local function cardHead(V, x, y, w, label, file, right)
  local C = ns.C
  if file then
    K.seal(V, file, x + 16, y + 14, 22)
    V.T(label, x + 50, y + 18, w - 66 - (right and 120 or 0), "label", C.gold)
  else
    K.label(V, label, x + 16, y + 14, w - 32 - (right and 120 or 0))
  end
  if right then V.T(right, x + w - 136, y + 16, 120, "small", C.dim, "RIGHT") end
  return y + (file and 46 or 36)
end

local function page(V, snapshot, learned, others, hidden, unavailable)
  local ui = V
  local C = ns.C
  local W, T, box, icon, btn, rect, hit = ui.W, ui.T, ui.box, ui.icon, ui.btn, ui.rect, ui.hit
  local y = 0
  local key = browse or shown
  local P = ns.P[key]
  local reading = snapshot[key] or {}
  local skill, cap = reading.rank, reading.cap
  local level = UnitLevel("player") or 1
  local crafting = P.steps[1].name ~= nil
  local limit, which = ns.profShopLimit(key, skill, cap)
  local custom = targets[key]
  local upto = custom or ((not shopAll) and limit or nil)
  local target = upto or P.steps[#P.steps].to
  local plan = crafting and { crafts = {}, products = {} } or nil
  local list = ns.profShopping(key, skill, cap, upto, plan)
  local routeY, materialsY
  local tier = skill and ns.profTier(key, skill, cap)

  -- the page's header: what you're reading, your skill, your rank as a tag
  local title = skill and (P.name .. " " .. skill .. (cap and (" / " .. cap) or "")) or
    (crafting and P.name or (P.name .. "  -  not learned"))
  y = K.header(V, W, browse and "BROWSING A GUIDE" or ((crafting and "CRAFTING" or "GATHERING") .. " GUIDE"), title,
    nil, nil, skill and (tier and tier.name or "Learned") or "Not learned", skill and C.gold or C.dim)
  if hidden then
    y = y + T("In the character window, open Skills and expand Professions.", 0, y, W, "body", C.dim) + 10
  end
  if unavailable then y = y + T("Profession skills are unavailable right now.", 0, y, W, "body", C.dim) + 10 end

  -- your skill: a seal, the bar to your cap and where this guide starts
  local headerY, top = y, y
  y = y + 14
  K.seal(V, P.icon, 18, y + 2, 36)
  if skill then
    local nextTier = P.tiers and select(2, ns.profTierDue(key, skill, cap, level))
    T(tier and tier.name or P.name, 68, y, W - 90, "label", C.gold)
    local line = cap and (skill .. " of " .. cap .. " skill") or (skill .. " skill")
    if cap and skill >= cap then line = line .. "  -  at your cap" end
    if reading.bonus then line = line .. "  -  your race adds " .. reading.bonus .. " on top" end
    T(line, 68, y + 16, W - 90, "body", C.light)
    if cap and cap > 0 then K.bar(V, 68, y + 36, W - 88, skill, cap, C.accent, 5) end
    y = y + 50
    if nextTier and nextTier.cap and nextTier.cap > (cap or 0) then
      y = y + T("Next: " .. nextTier.name .. " (cap " .. nextTier.cap .. ") at skill " .. nextTier.skill ..
        (nextTier.level and nextTier.level > 1 and (", level " .. nextTier.level) or "") .. ".", 68, y, W - 90, "small", C.dim) + 6
    end
  else
    local status = crafting and "Not learned  |  " or ""
    T("WHERE TO START", 68, y, W - 90, "label", C.gold)
    local h = T(status .. plain(P.tiers[1].where) .. ".", 68, y + 18, W - 90, "small", C.light)
    local near, place = ns.profWhereText(key, P.tiers[1])
    if place then h = h + 4 + T("Closest: " .. near:gsub("^Trainer: ", "") .. ".", 68, y + 22 + h, W - 90, "small", C.dim) end
    y = y + math.max(44, 24 + h)
    if place then y = y + wayButton(ui, key, P.tiers[1], "Learn " .. P.name, y, 68) + 4 end
  end
  if crafting then
    y = y + 6
    rect(16, y, W - 32, 1, { C.gold[1], C.gold[2], C.gold[3], 0.25 }, "border")
    y = y + 10
    local function setTarget(value)
      local n = tonumber(value)
      if n then
        targets[key] = math.max(math.min((skill or 1) + 1, 300), math.min(300, math.floor(n)))
        picked[key] = nil
      end
      ns.ui.refresh()
    end
    T("Target skill", 16, y + 5, 68, "small", C.light)
    btn("-", 84, y, 23, function() setTarget(target - 5) end, false, "Lower the target by 5 skill points.", true)
    local entry = ui.entry("ProfessionTarget", 115, y, 46, tostring(target), nil, setTarget, 3)
    entry:SetJustifyH("CENTER")
    entry:SetTextInsets(3, 3, 0, 0)
    entry:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    entry.tipTitle, entry.tipText = "Target skill", "Type a skill and press Enter to update the route."
    entry:SetScript("OnEnter", ns.art.showTip)
    entry:SetScript("OnLeave", ns.art.hideTip)
    btn("+", 169, y, 23, function() setTarget(target + 5) end, false, "Raise the target by 5 skill points.", true)
    if custom then
      btn("Reset", 200, y, 56, function() targets[key] = nil; ns.ui.refresh() end, false, "Return to the default target for this guide.", true)
    end
    btn("Route", W - 268, y, 72, function() ui.scrollTo(routeY) end, true, "Jump to the leveling route.", true)
    if #list > 0 or limit or custom then
      btn("Materials", W - 189, y, 83, function() ui.scrollTo(materialsY) end, false, "Jump to the shopping list.", true)
    end
    btn(showCosts and "Hide costs" or "Costs", W - 99, y, 83, function() showCosts = not showCosts; ns.ui.refresh() end, showCosts,
      "Toggle the details behind the route budget.", true)
    y = y + 36
    y = routeBudget(ui, y, list, plan) + 4
  end
  box(0, top, W, y - top + 6, C.panel, C.edgeSoft)
  y = y + 18

  -- training
  if skill then
    local due, nextTier = ns.profTierDue(key, skill, cap, level)
    if due then
      local action = nextTier.action or "Train"
      top = y
      local label, body
      if P.levelGatesUnconfirmed then
        label = due == "cap" and "AT YOUR CAP" or "CHECK " .. string.upper(nextTier.name)
        body = "Ask a trainer about " .. nextTier.name .. " at skill " .. nextTier.skill .. " for a cap of " .. nextTier.cap ..
          ". The character level requirement is unconfirmed. " .. whereLine(key, nextTier) .. "."
      elseif due == "train" then
        label = string.upper(action .. " " .. nextTier.name)
        body = "Raises your cap to " .. nextTier.cap .. ". Requires skill " .. nextTier.skill .. " and character level " .. nextTier.level ..
          ". " .. whereLine(key, nextTier) .. "."
      else
        local trained = ns.profTier(key, skill, cap)
        label = "AT YOUR CAP"
        body = action .. " " .. nextTier.name .. " at " .. nextTier.skill .. " (level " .. nextTier.level .. ") to go past " ..
          (trained and trained.cap or cap or skill) .. ". " .. whereLine(key, nextTier) .. "."
      end
      y = cardHead(V, 0, y, W, label, nextTier.item and BUY_ICON or "INV_Misc_Book_11", due == "train" and "Ready now" or nil)
      y = y + T(body, 16, y, W - 32, "body", C.light) + 8
      local _, place = ns.profWhereText(key, nextTier)
      if place then -- the guide's own text: other trainers, Zephras Isle, quest tips
        y = y + T(plain(nextTier.where) .. ".", 16, y, W - 32, "small", C.dim) + 8
      end
      for _, m in ipairs(nextTier.mats or {}) do
        local count = have(m[1])
        local label2 = m[2] .. " " .. m[1] .. (count and (" (you have " .. count .. ")") or "")
        y = y + T(label2, 16, y, W - 32, "body", C.light) + 6
      end
      for _, objective in ipairs(nextTier.objectives or {}) do
        y = y + T(plain(objective), 16, y, W - 32, "body", C.light) + 6
      end
      y = y + wayButton(ui, key, nextTier, action .. " " .. nextTier.name .. " " .. P.name, y)
      y = y + 6
      box(0, top, W, y - top, C.panel, C.gold)
      y = y + 14
    end
  end

  -- the step to do now (or the one clicked in the route), on a sheet of paper
  local stepY = y
  local step, index, browsing = viewStep(key, P, skill)
  if custom and (skill or 1) >= target and not browsing then step, index = nil, nil end
  top = y
  y = y + 18
  local ink, soft = C.ink or C.light, C.inkSoft or C.dim
  if not step then
    T("ROUTE COMPLETE", 22, y, W - 44, "label", soft)
    y = y + 18
    y = y + T("You reached " .. (skill or target) .. " " .. P.name .. ".", 22, y, W - 44, "body", ink) + 16
  else
    local label = browsing and "STEP PREVIEW" or (skill and "CURRENT STEP" or "FIRST STEP")
    T(label, 22, y, W / 2 - 22, "label", soft)
    T("Skill " .. step.from .. "-" .. math.min(step.to, custom or step.to), W / 2, y, W / 2 - 22, "label", soft, "RIGHT")
    y = y + 22
  end
  if step and step.name then
    icon(step.icon, 22, y, 46, step.name, plain(step.note))
    local from = (skill and not browsing) and skill or step.from
    local stepEnd = math.min(step.to, custom or step.to)
    local n = ns.craftsLeft(step, from, stepEnd) or 0
    local h = T(step.name, 80, y, W - 200, "head", ink)
    local sub = "About " .. n .. (n == 1 and " craft" or " crafts") .. " to skill " .. stepEnd
    local colour = skill and not browsing and recipeColor(step, skill)
    if colour then sub = sub .. "  |  " .. colour:gsub("^%l", string.upper) end
    local subH = T(sub, 80, y + h + 3, W - 200, "small", soft)
    if colour then
      local tint = colour == "orange" and { 0.85, 0.42, 0.1 } or colour == "yellow" and { 0.72, 0.58, 0.05 } or
        colour == "green" and { 0.15, 0.5, 0.15 } or { 0.4, 0.4, 0.4 }
      K.pill(V, colour:upper(), W - 110, y + 2, 88, tint, nil, true)
    end
    y = y + math.max(54, h + subH + 12)
    y = y + T(colorsLine(step), 22, y, W - 44, "small", soft) + 6
    local source = plain(step.source)
    if not source:find("^Known when") then
      source = whereLine(key, step) .. " (skill " .. step.learn .. ")"
    end
    y = y + T(source, 22, y, W - 44, "small", soft) + 8
    if not source:find("^Known when") and skill and not browsing and skill + 25 >= step.learn then
      y = y + wayButton(ui, key, step, "Learn " .. step.name, y, 22)
    end
    if step.tools then
      y = y + T("Tools: " .. table.concat(step.tools, ", "), 22, y, W - 44, "small", soft) + 6
    end
    if step.station then
      y = y + T("Station: " .. step.station, 22, y, W - 44, "small", soft) + 6
    end
    local rod = ns.profRod(key, step)
    if rod then
      local got = ns.profHasRod(key, rod)
      local line = "Rod: " .. rod.name
      if got == true then
        line = line .. " (you have it)"
      elseif got == false then
        local m = {}
        for _, x in ipairs(rod.mats or {}) do m[#m + 1] = x[2] .. " " .. x[1] end
        line = line .. " - you need it: " .. table.concat(m, ", ") .. " (learn at " .. rod.learn .. ")"
      end
      y = y + T(line, 22, y, W - 44, "small", got == false and (C.parchGold or { 0.6, 0.35, 0.05 }) or soft) + 8
    end
    local mats = step.mats or {}
    if #mats > 0 then
      rect(22, y + 2, W - 44, 1, { 0, 0, 0, 0.18 }, "border")
      y = y + 10
      T("MATERIALS FOR THIS STEP", 22, y, W - 140, "label", soft)
      if ns.itemCountAPI() then T("IN BAGS", W - 116, y, 94, "label", soft, "RIGHT") end
      y = y + 18
    end
    for _, m in ipairs(mats) do
      local got = have(m[1])
      local needed = n * m[2]
      if got then
        T(tostring(got), W - 116, y, 94, "body", got >= needed and { 0.12, 0.42, 0.12 } or soft, "RIGHT")
      end
      y = y + math.max(18, (T(needed .. " " .. m[1], 22, y, W - 140, "body", ink))) + 3
      local part = ns.profPart(key, m[1])
      local src = part and part.mats and part.mats[1]
      if src and ns.profHasRod(key, ns.profRod(key, part)) ~= false then  -- a part that needs a rod you lack can't be made
        local per = part.makes[2]
        local line
        if #part.mats == 1 then
          local h2 = have(src[1])
          line = "Make them from " .. src[1] .. " (" .. src[2] .. (per > 1 and (" makes " .. per) or " each") .. ")" ..
            (h2 and (": your " .. h2 .. " make " .. math.floor(h2 / src[2]) * per) or "")
        else
          local reagents = {}
          for _, mat in ipairs(part.mats) do reagents[#reagents + 1] = mat[2] .. " " .. mat[1] end
          local nPart = ns.profPartAvailable(part)
          line = "Make " .. per .. " from " .. table.concat(reagents, " + ") ..
            (nPart and (" (you can make " .. nPart .. ")") or "")
        end
        y = y + T(line, 32, y, W - 54, "small", soft) + 4
      end
    end
    y = y + 6
    if step.note and step.note ~= "" then y = y + T(plain(step.note), 22, y, W - 44, "body", ink) + 6 end
    if step.alt and step.alt ~= "" then y = y + T("Alternative: " .. plain(step.alt), 22, y, W - 44, "small", soft) + 6 end
    y = y + 10
  elseif step then -- Gathering
    y = y + T(plain(step.title), 22, y, W - 44, "head", ink) + 8
    if step.zones then
      y = y + T("Where: " .. plain(table.concat(ns.profZones(step), ", ")), 22, y, W - 44, "small", soft) + 6
    end
    for _, name in ipairs(step.herbs or step.veins or {}) do
      local node = ns.profNode(key, name)
      if node then
        icon(node.icon, 22, y, 30, node.name, node.ore)
        local col = skill and ("  " .. ns.profNodeColor(node, skill)) or ""
        T(node.name .. "  " .. node.skill .. col, 60, y + 1, W - 82, "body", ink)
        local h = T("Where: " .. table.concat(ns.profZones(node), ", "), 60, y + 17, W - 82, "small", soft)
        y = y + math.max(36, 21 + h)
      end
    end
    if P.smelt then y = y + T(smeltLine(P, step), 22, y, W - 44, "small", soft) + 6 end
    if step.note and step.note ~= "" then y = y + T(plain(step.note), 22, y, W - 44, "body", ink) + 6 end
    y = y + 10
  end
  box(0, top, W, y - top, C.parch, C.edge)
  y = y + 14

  -- next
  local nxt = step and P.steps[(index or 0) + 1]
  if nxt and (not custom or nxt.from < target) then
    top = y
    K.pill(V, "NEXT", 12, y + 9, 52, C.gold)
    if nxt.icon then K.seal(V, nxt.icon, 78, y + 7, 22) end
    T(nxt.from .. ": " .. (nxt.name or nxt.title), nxt.icon and 110 or 78, y + 11, W - 124, "body", C.light)
    box(0, top, W, 36, C.panel, C.edgeSoft)
    y = y + 50
  end

  -- the route: one row per step with a tag (Done / Now / Viewing / Buy) and its estimate
  routeY = y
  local routeTop = y
  y = cardHead(V, 0, y, W, "LEVELING ROUTE", nil, not crafting and "Select a step to preview" or nil)
  if crafting then
    btn("Overview", W - 108, routeTop + 10, 92, function() ui.scrollTo(headerY) end, false, "Return to the route overview.")
  end
  T("SKILL", 16, y, 60, "label", C.dim, "RIGHT")
  T("STEP", 120, y, W - 240, "label", C.dim)
  if P.steps[1].name then T("EST. CRAFTS", W - 120, y, 100, "label", C.dim, "RIGHT") end
  y = y + 18
  for i, s in ipairs(P.steps) do
    if custom and s.from >= target then break end
    local finish = math.min(s.to, custom or s.to)
    local mine = skill and skill >= s.from and skill < finish
    local done = skill and skill >= finish
    local height = math.max(26, 10 + T(s.name or s.title, 120, y + 6, W - 300, "body", done and C.dim or C.light))
    T(s.from .. "-" .. finish, 16, y + 7, 60, "label", done and C.goldDim or C.gold, "RIGHT")
    if s.icon then
      local g = K.glyph(V, s.icon, 88, y + (height - 20) / 2, 20)
      if g and done then g:SetVertexColor(0.55, 0.55, 0.55) end
    end
    if index == i then rect(8, y, W - 16, height, { C.accent[1], C.accent[2], C.accent[3], 0.18 }, nil, 2)
    elseif i % 2 == 0 then rect(8, y, W - 16, height, { 1, 1, 1, 0.035 }) end
    if mine then rect(8, y, 3, height, C.gold, "border", 1) end
    local tag, tagColor
    if mine then tag, tagColor = "NOW", C.accent
    elseif index == i and browsing then tag, tagColor = "VIEWING", C.gold
    elseif done then tag, tagColor = "DONE", C.green
    elseif s.item and not knows(s.spell) then tag, tagColor = (s.source or ""):find("^Quest") and "QUEST" or "BUY", C.gold end
    if tag then K.pill(V, tag, W - 176, y + (height - 16) / 2, 56, tagColor, 16) end
    local n = s.name and ns.craftsLeft(s, custom and mine and skill or s.from, finish)
    if n then T(tostring(n), W - 120, y + 8, 100, "small", C.dim, "RIGHT") end
    hit(8, y, W - 16, height, s.from .. "-" .. finish .. ": " .. (s.name or s.title), plain(s.note), function()
      -- your own step takes you back to "do this now"
      picked[key] = (not mine) and { index = i, at = skill } or nil
      ns.ui.refresh()
      ui.scrollTo(stepY)
    end)
    y = y + height + 2
    for at, note in pairs(P.notes or {}) do
      if tonumber(at) == finish then
        y = y + T("At " .. at .. ": " .. plain(note), 120, y, W - 140, "small", C.dim) + 4
      end
    end
  end
  y = y + 10
  box(0, routeTop, W, y - routeTop, C.panel, C.edgeSoft)
  y = y + 14

  -- recipes the route needs from a vendor, a quest or the world: who, where, and the way there
  local buys = recipeBuys(key, P)
  if #buys > 0 then
    top = y
    y = cardHead(V, 0, y, W, "RECIPES TO BUY", BUY_ICON, "Not taught by trainers")
    for _, r in ipairs(buys) do
      local past = skill and r.step.to and skill >= r.step.to
      local text, place = ns.profWhereText(key, r.step)
      local state, stateColor
      if r.known == true then state, stateColor = "KNOWN", C.green
      elseif r.bags and r.bags > 0 then state, stateColor = "IN BAGS", C.green
      elseif past then state, stateColor = "PASSED", C.dim
      elseif r.kind == "quest" then state, stateColor = "QUEST", C.gold
      elseif r.kind == "find" then state, stateColor = "FIND", C.dim
      elseif skill and skill + 25 >= r.learn then state, stateColor = "BUY SOON", C.accent
      else state, stateColor = "BUY", C.gold end
      K.seal(V, r.step.icon or BUY_ICON, 18, y + 3, 26)
      local h = T(r.item, 56, y, W - 290, "body", (past or r.known) and C.dim or C.light)
      local why = "Skill " .. r.learn .. (r.step.name and r.step.name ~= r.item:gsub("^[^:]+: ", "") and (" for " .. r.step.name) or "")
      h = h + T(why, 56, y + h + 2, W - 290, "small", C.goldDim or C.dim) + 2
      h = h + T(place and text or plain(r.step.source or ""), 56, y + h + 2, W - 150, "small", C.dim) + 4
      K.pill(V, state, W - 222, y + 2, 72, stateColor)
      if place and not (r.known or past) then
        local pointing = ns.questErrand and ns.questErrand()
        local on = pointing and pointing.npc == place.name
        btn(on and ("Back to " .. ns.questErrandBack()) or "Show the way", W - 140, y, 124, function()
          ns.profShowWay(place, (r.kind == "quest" and "Quest for " or "Buy ") .. r.item)
          ns.ui.refresh()
        end, on, "Point the arrow at " .. place.name .. " in " .. place.zone .. ".", true).codexLabel = "Way to " .. r.item
      end
      y = y + math.max(34, h + 8)
    end
    y = y + 4
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 14
  end

  -- Shopping list and its scope controls.
  if #list > 0 or (crafting and (limit or custom)) then
    materialsY = y
    top = y
    y = cardHead(V, 0, y, W, "SHOPPING LIST TO " .. (upto or 300), "INV_Misc_Bag_10", skill and ("from " .. skill) or "from 1")
    if limit or custom then
      local mine = which == "cap"
      local labels = limit and { "To " .. limit .. (mine and " (your cap)" or " (next cap)"), "To 300" } or { "To 300" }
      y = y + ui.segments(16, y, W - 32, labels,
        not custom and (upto and 1 or #labels) or nil, function(i)
          targets[key] = nil
          shopAll = i == #labels
          ns.ui.refresh()
        end) + 10
    end
    if #list == 0 then
      y = y + T("Nothing to buy before " .. target .. ".", 16, y, W - 32, "body", C.light) + 6
    end
    local skips = 0
    for _, m in ipairs(list) do if shopSkipped(m[1]) then skips = skips + 1 end end
    if #list > 0 then
      y = y + T("Remove a material you already have plenty of (Empty Vials, thread): it stays listed, " ..
        "left out of the costs. The Auction Codex shopping list leaves it out too.", 16, y, W - 32, "small", C.dim) + 8
    end
    for _, m in ipairs(list) do
      local off = shopSkipped(m[1])
      local text = m[2] .. " " .. m[1]
      if m.via then
        local part = ns.profPart(key, m.via.made or "") or {}
        local shared = part.mats and #part.mats > 1 and m.via.raw < m[2]
        local h = shared and have(m[1]) or ns.profHave(key, m[1])
        local what = part.unit or (m.via.part:find("^Bolt") and "bolts") or "parts"
        local use = shared and ("includes " .. m.via.raw .. " for ") or "for "
        text = text .. " (" .. use .. m.via.n .. " " .. what .. (h and (", you have " .. h) or "") .. ")"
      end
      local gem = rect(16, y + 8, 4, 4, { C.gold[1], C.gold[2], C.gold[3], off and 0.25 or 0.7 }, "border", 1, "gem")
      if gem.SetRotation then gem:SetRotation(math.rad(45)) end
      local h = T(text .. (off and "  -  removed" or ""), 28, y + 3, W - 146, "body", off and C.dim or C.light)
      btn(off and "Add back" or "Remove", W - 108, y, 92, function()
        local d = ns.db()
        if type(d.shopSkip) ~= "table" then d.shopSkip = {} end
        d.shopSkip[m[1]] = not d.shopSkip[m[1]] or nil
        ns.ui.refresh()
      end, off, off and ("Count " .. m[1] .. " in the shopping list and its costs again.")
        or ("Leave " .. m[1] .. " out of the costs and the Auction Codex shopping. It stays listed here."), true).codexLabel = "Tick " .. m[1]
      y = y + math.max(26, h + 8)
    end
    if skips > 0 then
      y = y + T(skips .. (skips == 1 and " material removed" or " materials removed") .. ": not counted in the costs above.",
        16, y + 2, W - 32, "small", C.goldDim or C.dim) + 4
    end
    y = y + T("Estimates account for yellow and green recipes, which can take extra crafts.", 16, y + 4, W - 32,
      "small", C.dim) + 14
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 14
  end
  if P.cloth then
    top = y
    y = cardHead(V, 0, y, W, "CLOTH", "INV_Fabric_Linen_01")
    local need = ns.profClothFor(key, (ns.profStep(key, skill or 1)))  -- your step's, not a browsed one
    local rows = {}
    for _, c in ipairs(P.cloth) do if c.name == need then rows[#rows + 1] = c end end
    for _, c in ipairs(P.cloth) do if c.name ~= need then rows[#rows + 1] = c end end
    for _, c in ipairs(rows) do
      icon(c.icon, 16, y, 30, c.name, "Humanoids level " .. c.levels)
      T(c.name .. (c.name == need and "  -  you need this now" or ""), 54, y + 1, W - 70, "body",
        c.name == need and C.gold or C.light)
      local h = T("Humanoids level " .. c.levels .. ". Where: " .. table.concat(ns.profZones(c), ", "), 54, y + 17, W - 70, "small", C.dim)
      y = y + math.max(36, 21 + h)
    end
    y = y + T("Thread, dyes and Bleach: Tailoring and trade supply vendors (most trainers have one nearby).", 16, y + 2,
      W - 32, "small", C.dim) + 12
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 14
  end
  if P.disenchant then
    top = y
    y = cardHead(V, 0, y, W, "DISENCHANTING", "INV_Enchant_DustStrange")
    y = y + T(plain(P.disenchant.note or ""), 16, y, W - 32, "small", C.dim) + 6
    local need = ns.deNeeded(key, (ns.profStep(key, skill or 1)))
    local function wanted(b)
      return need[b.dust] or need[b.essence] or (b.shard and need[b.shard]) or (b.epic and need[b.epic])
    end
    local rows = {}
    for _, b in ipairs(P.disenchant.bands or {}) do if wanted(b) then rows[#rows + 1] = b end end
    for _, b in ipairs(P.disenchant.bands or {}) do if not wanted(b) then rows[#rows + 1] = b end end
    for _, b in ipairs(rows) do
      local w = wanted(b)
      y = y + T("Item level " .. b.from .. "-" .. b.to .. "  -  " .. b.dust .. ", " .. b.essence ..
        (b.shard and (", " .. b.shard) or "") .. (b.epic and (", " .. b.epic .. " (epic)") or "") ..
        (w and "  -  you need this now" or ""), 16, y, W - 32, "small", w and C.gold or C.light) + 3
    end
    y = y + T("3 Lesser make 1 Greater, and back: right-click the essence.", 16, y + 3, W - 32, "small", C.dim) + 10
    local items = ns.deBagItems(key)
    if items then
      y = y + K.label(V, "IN YOUR BAGS", 16, y, W - 32, C.goldDim)
      if #items == 0 then
        y = y + T("No material estimates for gear in your bags.", 16, y, W - 32, "small", C.dim) + 4
      else
        local function gives(it) for _, g in ipairs(it.gives) do if need[g] then return true end end end
        table.sort(items, function(a, b)
          local ga, gb = gives(a) and 1 or 0, gives(b) and 1 or 0
          if ga ~= gb then return ga > gb end
          if a.level ~= b.level then return a.level < b.level end
          return a.name < b.name
        end)
        for i = 1, math.min(8, #items) do
          local it = items[i]
          y = y + T(it.name .. " (item level " .. it.level .. "): " .. table.concat(it.gives, " or "), 16, y, W - 32, "small",
            gives(it) and C.gold or C.light) + 3
        end
      end
    end
    y = y + 10
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 14
  end
  if P.camp then
    top = y
    y = cardHead(V, 0, y, W, "CAMP OBJECTS", "INV_Misc_Bag_EnchantedRunecloth")
    for _, c in ipairs(P.camp) do
      y = y + T(c.skill .. "  " .. c.name .. "  -  " .. plain(c.source) .. ". " .. plain(c.text), 16, y, W - 32, "small", C.light) + 4
    end
    y = y + 10
    box(0, top, W, y - top, C.panel, C.edgeSoft)
    y = y + 14
  end
  return y
end

local function renderer(_, snapshot)
  local root = ns.ui
  local C = ns.C
  local canvasWidth, viewport = root.canvasSize()
  local V = K.view(root, PAGE_X, 0, canvasWidth - PAGE_X)
  local names = profNames()
  local height

  snapshot = snapshot or ns.profSkillSnapshot()
  displayed = snapshot
  local learned, hidden, unavailable = {}, false, false
  for _, key in ipairs(ns.PROF_ORDER) do
    local reading = snapshot[key]
    if reading then
      if reading.rank then learned[#learned + 1] = key end
      hidden = hidden or reading.hidden
      unavailable = unavailable or reading.unavailable
    end
  end
  if pending then
    local reading = snapshot[pending]
    if reading and reading.rank then choose(pending)
    elseif not (reading and (reading.hidden or reading.unavailable)) then pending = nil end
  end
  local selected = shown and snapshot[shown]
  if not (selected and selected.rank) then
    if not pending and selected and (selected.hidden or selected.unavailable) then pending = shown end
    shown = learned[1]
  end
  if browse and snapshot[browse] and snapshot[browse].rank then choose(browse) end -- learned it meanwhile

  -- the guides the client says you haven't learned (a closed Skills heading or a failed read could be
  -- hiding one you have, so those hide the list)
  local others = {}
  for _, k in ipairs(ns.PROF_ORDER) do
    local r = snapshot[k]
    if ns.P and ns.P[k] and r and not (r.rank or r.hidden or r.unavailable) then others[#others + 1] = k end
  end
  local picker = (grid or not (browse or shown)) and #others > 0

  -- the spine: your professions, then Other guides
  local entries = {}
  for _, k in ipairs(learned) do
    local r = snapshot[k]
    entries[#entries + 1] = { k, ns.P[k].name, ns.P[k].icon, ns.P[k].name, "Show the " .. ns.P[k].name .. " guide.", nil, nil,
      r.rank .. (r.cap and (" / " .. r.cap) or "") }
  end
  if browse and not grid then
    entries[#entries + 1] = { "browse", ns.P[browse].name, ns.P[browse].icon, "Reading " .. ns.P[browse].name,
      "The guide you're reading.", nil, nil, "not learned" }
  end
  if (#learned > 0 or browse) and #others > 0 then
    entries[#entries + 1] = { "others", #learned > 0 and "Other guides" or "All guides", OTHER_ICON,
      #learned > 0 and "Other guides" or "All guides",
      "Browse trainers, leveling routes and shopping lists for other professions.", #others, C.dim }
  end
  local active = picker and "others" or (browse and "browse") or shown
  local railH = ns.windowFitsPage() and 470 or math.max(470, viewport or 0)

  local ok, err = pcall(function()
    if names == "" then
      height = V.T("No profession guides in this build.", 0, 0, V.W, "body", C.dim) + 10
      return
    end
    if picker then
      height = pickerPage(V, 0, learned, others, hidden, unavailable)
    elseif browse or shown then
      height = page(V, snapshot, learned, others, hidden, unavailable)
    else
      local y = K.header(V, V.W, "PROFESSION GUIDES", "Your professions")
      if hidden then y = y + V.T("In the character window, open Skills and expand Professions.", 0, y, V.W, "body", C.dim) + 10 end
      if unavailable then y = y + V.T("Profession skills are unavailable right now.", 0, y, V.W, "body", C.dim) + 10 end
      height = y
    end
  end)
  if not ok then error(err) end
  local bottom = K.spine(root, math.max(railH, height + 8), "PROFESSIONS", entries, active, function(k)
    if k == "others" then grid = not grid
    elseif k ~= "browse" then choose(k)
    else grid = false end
    root.refreshTop()
  end, RAIL_W)
  if #learned == 0 and not browse then
    root.T(hidden and "Open Skills to read yours" or "None learned yet", 10, bottom + 4, RAIL_W - 20, "small", C.dim, "CENTER")
  end
  local foot = height
  height = math.max(470, height + 8)
  if K.on() then ns.art.book.leather(root, C, 0, 0, canvasWidth, math.max(height, viewport or 0)) end
  return height, foot, RAIL_W + 14
end

ns.addTab("professions", "Professions", renderer)
