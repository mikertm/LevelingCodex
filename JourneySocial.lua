-- JourneySocial.lua: the social side of the journal (after JourneyCompanions.lua).
--   journey.sighted[name] = { f, l, n, d, ld, c, r, lv, g, z, bgw, bgv, slain, wit }: players you saw nearby
--     (a nameplate, your target or the mouse), pencilled in. One sighting per S.SIGHT_GAP; d = days seen.
--     Forgotten after S.FORGET_DAYS unless they matter (S.matters). Only friendly players, and none new
--     while you rest in a town or inn (people already in the book still count there).
--   journey.trace[name] = { heat[map][cell] = n (5% cells), days[day] = n, nd, last }: where and when.
--   journey.people[name] (JourneyTales.lua's) gains whispers, witness, saved, killedMe, camp, toasts,
--     added (by hand), codex = { ep, day, moments, level, bond, at } (their Codex journal, by party sync).
--   journey.tags[name] = { Friend = true, ... } (S.TAGS); journey.diary[name] = { { t, s, l, z } } (dated
--     entries, S.DIARY_MAX); journey.forgotten[name] = t (removed by you: nothing records them again until
--     you add them back); journey.bonds[name] = rank (S.BONDS; the first run seeds without cards);
--     journey.fellowships[key] = { names, secs, first, last, days, ld, quests, bosses, runs, wipes, deaths,
--     levels, dungeons, formed, auto, named } (key = the sorted names of 2+ party members);
--     journey.portraits = { { t, k, w, z, l, c, who = { { n, c, l } } } }; journey.signatures[name] =
--     { { t, s, z } }; journey.anniv["name:days"] = t.
-- Codex to Codex (addon messages, prefix S.PREFIX, party or whisper): HI (your epithet, day, moments,
-- level and your bond with each of them), SQ (please sign), SG (a signature, only after you asked), TS
-- (a toast), LV (a level reached at your side). db.noJourneyShare turns it off; db.noSocialCards the
-- reunion, bond, fellowship and signature cards. ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
local function try(...) return Q.try(...) end

local S = {}
J.social = S

S.SIGHT_GAP = 600
S.FORGET_DAYS = 30
S.SEEN_MAX = 400
S.REUNION_GAP = 2 * 86400
S.MISS_DAYS = 10
S.CARD_GAP = 20
S.FORM_SECS = 1800
S.PORTRAITS_MAX = 60
S.DIARY_MAX = 12
S.DAYS_KEPT = 90
S.SIGN_MAX = 120
S.SIGN_WINDOW = 1800   -- a request stays open this long (seconds)
S.ACK_WAIT = 6         -- the other journal's "got it" should come within this
S.TRACE_DAYS = 120
S.PREFIX = "LevCodexJ"
S.TAGS = { "Friend", "Guildmate", "Healer", "Tank", "Rival" }
S.TAG_TIPS = { Friend = "Someone you'd travel with again.", Guildmate = "In your guild.", Healer = "The one who keeps you standing.",
  Tank = "The one who takes the hits.", Rival = "A thorn in your side, or a friendly race to 60." }
S.BONDS = { { "Stranger", 0 }, { "Acquaintance", 10 }, { "Ally", 60 }, { "Companion", 200 }, { "Sworn Friend", 600 } }
S.ANNIV = { { 30, "a month" }, { 100, "a hundred days" }, { 365, "a year" }, { 730, "two years" } }
-- moment kinds a fellowship counts, and the counter each adds to
S.GROUP_COUNTS = { quest = "quests", chain = "quests", elite = "quests", boss = "bosses", dungeon = "dungeons", run = "runs",
  wipe = "wipes", death = "deaths", level = "levels" }

J.ICON.whisper = "INV_Letter_01"
J.ICON.reunion = "Spell_Holy_PrayerOfFortitude"
J.ICON.bond = "Spell_Holy_HolyBolt"
J.ICON.fellowship = "INV_BannerPVP_02"
J.ICON.signed = "INV_Scroll_03"
J.ICON.toast = "INV_Drink_05"
J.ICON.thanks = "INV_Misc_Bandage_15"
J.ICON.memory = "INV_Misc_Book_09"
J.ICON.cheer = "Ability_Warrior_BattleShout"
J.ICON.anniversary = "INV_Misc_Gift_01"
J.KEEP.bond, J.KEEP.fellowship, J.KEEP.signed, J.KEEP.anniversary = true, true, true, true
J.KEEP.memory = true

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
function S.countKeys(t) local c = 0; for _ in pairs(type(t) == "table" and t or {}) do c = c + 1 end; return c end
local function num(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return tonumber(v)
end
local function n0(v) return tonumber(v) or 0 end
local function short(name)
  if type(name) ~= "string" then return nil end
  if type(issecretvalue) == "function" and issecretvalue(name) then return nil end
  name = name:match("^([^%-]+)") or name
  if name == "" or name == "Unknown" then return nil end
  return name
end
S.short = short
local function me() return short((try(UnitName, "player"))) or "" end
local function isMe(name) return name == me() or J.isMe(name) end
local function day(t) return math.floor((tonumber(t) or now()) / 86400) end
local function zone() local _, land = J.here(); return plain(land or J.zoneName() or "the wilds") end
local function fill(lines, seed, vars) return J.fill(J.pick(lines, seed), vars) end
local function Co_name(name) return J.companions and J.companions.nameText(name) or plain(name) end
S.nameText = Co_name
local function Co_party()
  local set = {}
  for _, p in ipairs(S.party()) do set[p.name] = p end
  return set
end
S.partySet = Co_party

local TABLES = { "sighted", "trace", "tags", "diary", "forgotten", "bonds", "fellowships", "disbanded", "portraits", "signatures", "anniv",
  "people", "pals", "fellows", "wrote", "memories", "blocked", "noteRemind" }
local function journal()
  local j = J.data()
  for _, k in ipairs(TABLES) do if type(j[k]) ~= "table" then j[k] = {} end end
  return j
end
S.journal = journal

-- The first name of a name ("Silfer Strife" -> "silfer"): Forever names carry a surname, and the game
-- gives some names with it and some without, so records are matched on the first name.
local function firstName(name)
  name = short(name)
  if not name then return nil end
  return (name:match("^([^%s%._|]+)") or name):lower()
end
S.firstName = firstName

-- Is this name you (with or without your surname)?
function J.isMe(name)
  local f = firstName(name)
  if not f then return false end
  if f == firstName((try(UnitName, "player"))) then return true end
  local mine = J.voice and J.voice.names and (J.voice.names())
  return mine ~= nil and f == firstName(mine)
end

function J.isForgotten(name)
  local f = J.data().forgotten
  name = short(name)
  if name == nil or type(f) ~= "table" then return false end
  if f[name] ~= nil then return true end
  local first = firstName(name)
  for k in pairs(f) do if firstName(k) == first then return true end end
  return false
end

-- A person record (JourneyTales' journey.people), made when missing.
local function person(name, field, n)
  name = short(name)
  if not name or isMe(name) or J.isForgotten(name) then return nil end
  local j = journal()
  local p = j.people[name]
  if type(p) ~= "table" then p = { met = now() }; j.people[name] = p end
  if field then p[field] = n0(p[field]) + (n or 1) end
  p.last = now()
  return p
end
S.person = person

----------------------------------------------------------------------------
-- Who matters, and the bond
----------------------------------------------------------------------------


function S.tagged(name, tag)
  local t = journal().tags[name]
  if type(t) ~= "table" then return false end
  if tag then return t[tag] == true end
  return next(t) ~= nil
end

function S.signatures(name)
  local s = journal().signatures[name]
  return type(s) == "table" and s or {}
end
-- The lines you wrote in their journal (newest first, 5 kept).
function S.wrote(name)
  local s = journal().wrote[name]
  return type(s) == "table" and s or {}
end

-- The bond's score: time together and everything you shared.
function S.score(name)
  local j = journal()
  local pal, f, p, s = j.pals[name], j.fellows[name], j.people[name], j.sighted[name]
  pal = type(pal) == "table" and pal or {}
  f = type(f) == "table" and f or {}
  p = type(p) == "table" and p or {}
  s = type(s) == "table" and s or {}
  local score = n0(pal.seconds) / 60 + n0(f.quests) * 2 + n0(f.bosses) * 5 + n0(f.runs) * 8 + n0(f.levels) * 3 + n0(f.close) * 4
    + n0(f.deaths) * 2 + n0(f.rares) * 3 + n0(f.bgs) * 3 + n0(p.rez) * 15 + n0(p.saved) * 10 + n0(p.trades) * 4 + n0(p.duels) * 3
    + n0(p.waves) * 2 + math.min(20, n0(p.whispers)) * 3 + n0(p.witness) + n0(p.camp) * 4 + n0(p.toasts) * 3
    + math.min(30, n0(s.d)) * 2 + #S.signatures(name) * 10
  if S.tagged(name, "Friend") then score = score + 30 end
  if S.tagged(name, "Guildmate") then score = score + 10 end
  return math.floor(score)
end

-- rank (1-5), its name, the score, the score the next rank needs (nil at the top).
function S.bond(name)
  local score = S.score(name)
  local rank = 1
  for i, b in ipairs(S.BONDS) do if score >= b[2] then rank = i end end
  local nxt = S.BONDS[rank + 1]
  return rank, S.BONDS[rank][1], score, nxt and nxt[2] or nil
end

function S.inBook(name)
  local j = journal()
  if not name or J.isForgotten(name) then return false end
  local pal = j.pals[name]
  if type(pal) == "table" and n0(pal.seconds) >= 300 then return true end
  if type(j.people[name]) == "table" then return true end
  if S.tagged(name) then return true end
  if type(j.notes) == "table" and j.notes[name] then return true end
  return n0(j.bonds[name]) >= 2
end

function S.matters(name)
  local j = journal()
  if type(j.pals[name]) == "table" or type(j.fellows[name]) == "table" or type(j.people[name]) == "table" then return true end
  if S.tagged(name) or (j.notes and j.notes[name]) or (type(j.diary[name]) == "table" and #j.diary[name] > 0) then return true end
  local s = j.sighted[name]
  if type(s) == "table" and (n0(s.d) >= 5 or n0(s.bgw) + n0(s.bgv) >= 2 or n0(s.slain) >= 2) then return true end
  return false
end

-- The last time you were near them, by any record.
function S.lastContact(name)
  local j = journal()
  local t = 0
  local function take(v) v = tonumber(v); if v and v > t then t = v end end
  if type(j.fellows[name]) == "table" then take(j.fellows[name].last) end
  if type(j.sighted[name]) == "table" then take(j.sighted[name].l) end
  if type(j.people[name]) == "table" then take(j.people[name].last); take(j.people[name].met) end
  if type(j.trace[name]) == "table" then take(j.trace[name].last) end
  if t == 0 and type(j.pals[name]) == "table" then take(j.pals[name].first) end
  return t > 0 and t or nil
end

-- When you first met them, by any record.
function S.firstMet(name)
  local j = journal()
  local t
  local function take(v) v = tonumber(v); if v and (not t or v < t) then t = v end end
  if type(j.pals[name]) == "table" then take(j.pals[name].first) end
  if type(j.fellows[name]) == "table" then take(j.fellows[name].met) end
  if type(j.people[name]) == "table" then take(j.people[name].met) end
  if type(j.sighted[name]) == "table" then take(j.sighted[name].f) end
  return t
end

----------------------------------------------------------------------------
-- Cards (one at a time, S.CARD_GAP apart, held in combat)
----------------------------------------------------------------------------
local cards, lastCard = {}, -1e9
function S.flushCards()
  if #cards == 0 then return end
  if try(InCombatLockdown) == true then return end
  local t = GetTime()
  if t - lastCard < S.CARD_GAP then
    if not S.cardWait then
      S.cardWait = true
      ns.after(S.CARD_GAP - (t - lastCard) + 0.1, function() S.cardWait = nil; S.flushCards() end)
    end
    return
  end
  local c = table.remove(cards, 1)
  lastCard = t
  ns.showCard(c[1], c[2], c[3], c[4], { tab = "journey" }, c[5])
  if #cards > 0 then S.flushCards() end
end
-- onClick replaces the default (their page in your journal); hint is the card's foot line; urgent puts
-- it at the front of the queue (someone is waiting on you).
function S.card(title, sub, rows, name, onClick, hint, urgent)
  if ns.db().noSocialCards then return end
  local open = function()
    if name and J.companions then J.companions.select(name) end
    if J.openPage then J.openPage("Companions") end
    ns.openTab("journey")
  end
  local c = { title, sub, rows, onClick or open, hint or "Click to open their page  -  right-click to dismiss" }
  if urgent then table.insert(cards, 1, c) else cards[#cards + 1] = c end
  if #cards > 4 then table.remove(cards) end
  -- someone is waiting: at most a few seconds after the card on screen, never the full gap
  if urgent then lastCard = math.min(lastCard, GetTime() - S.CARD_GAP + 3) end
  if urgent then ns.after(3.1, S.flushCards) end
  S.flushCards()
end
S.cardQueue = cards

----------------------------------------------------------------------------
-- Where and when (the heat map and the timeline)
----------------------------------------------------------------------------
function S.trace(name, w)
  if not name or J.isForgotten(name) then return end
  local j = journal()
  local tr = j.trace[name]
  if type(tr) ~= "table" then tr = {}; j.trace[name] = tr end
  if type(tr.heat) ~= "table" then tr.heat = {} end
  if type(tr.days) ~= "table" then tr.days = {}; tr.nd = 0 end
  w = w or 1
  local d = day()
  if not tr.days[d] then
    tr.nd = n0(tr.nd) + 1
    if tr.nd > S.TRACE_DAYS then
      local oldest
      for k in pairs(tr.days) do if not oldest or k < oldest then oldest = k end end
      if oldest then tr.days[oldest] = nil; tr.nd = tr.nd - 1 end
    end
  end
  tr.days[d] = n0(tr.days[d]) + w
  local _, _, map, x, y = J.here()
  x, y = num(x), num(y)
  if map and x and y and not J.inInstance() then
    local cell = math.floor(math.max(0, math.min(99.9, x)) / 5) * 20 + math.floor(math.max(0, math.min(99.9, y)) / 5)
    local h = tr.heat[map]
    if type(h) ~= "table" then h = {}; tr.heat[map] = h end
    h[cell] = n0(h[cell]) + w
  end
  tr.last = now()
end

-- The map you were together on most: map, cells, total.
function S.heat(name)
  local tr = journal().trace[name]
  if type(tr) ~= "table" or type(tr.heat) ~= "table" then return nil end
  local best, most, cells
  for map, h in pairs(tr.heat) do
    local n = 0
    for _, v in pairs(h) do n = n + n0(v) end
    if n > (most or 0) then best, most, cells = map, n, h end
  end
  return best, cells, most
end

----------------------------------------------------------------------------
-- Players nearby
----------------------------------------------------------------------------
local function safe(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return type(v) == "string" and v ~= "" and v or nil
end
local glanceAt -- set below: name -> GetTime of the last look (a minute between)
local function unitInfo(unit, glancing)
  if try(UnitExists, unit) == false then return nil end
  if try(UnitIsPlayer, unit) ~= true then return nil end
  if try(UnitIsUnit, unit, "player") == true then return nil end
  local name = short((try(UnitName, unit)))
  if not name or isMe(name) then return nil end
  -- a mouseover or nameplate of someone looked at under a minute ago: nothing to read (these
  -- fire many times a second in a town; the full read built a table each time)
  if glancing and glanceAt and glanceAt[name] and GetTime() - glanceAt[name] < 60 then return nil end
  local friend = try(UnitIsFriend, "player", unit)
  local _, class = try(UnitClass, unit)
  local _, race = try(UnitRace, unit)
  local guild = safe((try(GetGuildInfo, unit)))
  return { name = name, friend = friend == true or friend == 1, class = safe(class), race = safe(race), level = num((try(UnitLevel, unit))),
    guild = guild and plain(guild) or nil }
end
S.unitInfo = unitInfo

local function remember(s, info)
  s.c = type(info.class) == "string" and info.class or s.c
  s.r = type(info.race) == "string" and plain(info.race) or s.r
  s.lv = info.level or s.lv
  s.g = info.guild or s.g
end

local glance = {} -- name -> GetTime of the last look this session (a minute between)
glanceAt = glance
local session = { reunited = {} }
S.session = session

function S.reunion(name, joined, gap)
  if session.reunited[name] then return end
  session.reunited[name] = true
  local days = math.max(2, math.floor(gap / 86400))
  local who = plain(name)
  local text
  if joined then
    text = fill({ "%who% joined you again in %zone%, %days% days since you last rode together",
      "Back in a party with %who% in %zone%, after %days% days apart" }, who .. now(), { who = who, zone = zone(), days = days })
  else
    text = fill({ "Crossed paths with %who% again in %zone%, %days% days on", "A familiar face in %zone%: %who%, %days% days since you last met" },
      who .. now(), { who = who, zone = zone(), days = days })
  end
  J.add("reunion", text, "Reunion", { who = name })
  local _, bondName = S.bond(name)
  local rows = { { J.ICON.reunion, joined and "Joined your party" or "Nearby", days .. " days since you last met" } }
  rows[#rows + 1] = { J.ICON.bond, "Your bond", bondName }
  local f = journal().fellows[name]
  if type(f) == "table" and n0(f.quests) > 0 then rows[#rows + 1] = { J.ICON.quest, "Together", n0(f.quests) .. " quests" } end
  S.card("A FAMILIAR FACE", Co_name(name) .. (joined and " is back in your party" or " is nearby"), rows, name)
end

-- A player you saw (a nameplate, your target, the mouse): pencil them in, or note a known face.
function S.sighted(info)
  if not info or not info.name or J.isForgotten(info.name) then return end
  local name = info.name
  local t = GetTime()
  if glance[name] and t - glance[name] < 60 then return end
  glance[name] = t
  local j = journal()
  local book = S.inBook(name)
  local s = j.sighted[name]
  if type(s) ~= "table" then
    if not info.friend then return end
    if try(IsResting) == true and not book then return end
    s = { f = now(), n = 0, d = 0 }
    j.sighted[name] = s
    S.prune()
  end
  remember(s, info)
  local last = S.lastContact(name)
  if now() - n0(s.l) >= S.SIGHT_GAP then
    s.n = n0(s.n) + 1
    local d = day()
    if s.ld ~= d then s.ld, s.d = d, n0(s.d) + 1 end
    s.z = zone()
    S.trace(name, 1)
    if book and last and now() - last >= S.REUNION_GAP and not Co_party()[name] then S.reunion(name, false, now() - last) end
  end
  s.l = now()
  if book then S.remindNote(name, info.how or "seen") end
end


-- Party members now: { name, unit, class, level, race } (not in a raid; forgotten names left out).
function S.party()
  local out = {}
  if try(IsInRaid) == true then return out end
  local n = num(try(GetNumSubgroupMembers)) or 0
  for i = 1, math.min(4, n) do
    local unit = "party" .. i
    local name = short((try(UnitName, unit)))
    if name and not J.isForgotten(name) then
      local _, class = try(UnitClass, unit)
      local _, race = try(UnitRace, unit)
      out[#out + 1] = { name = name, unit = unit, class = class, race = race, level = num((try(UnitLevel, unit))) }
    end
  end
  return out
end

-- Friendly players near you now (nameplates), and the party when it's in sight.
function S.nearby()
  local out, seen = {}, {}
  for i = 1, 40 do
    local unit = "nameplate" .. i
    if try(UnitExists, unit) == true then
      local info = unitInfo(unit)
      if info and info.friend and not seen[info.name] and not J.isForgotten(info.name) then seen[info.name] = true; out[#out + 1] = info.name end
    end
  end
  for _, p in ipairs(S.party()) do
    if not seen[p.name] and try(UnitIsVisible, p.unit) ~= false then seen[p.name] = true; out[#out + 1] = p.name end
  end
  return out
end

-- Forget pencilled names after S.FORGET_DAYS unless they matter; keep the list under S.SEEN_MAX.
function S.prune(force)
  local tnow = GetTime()
  if not force and S.prunedAt and tnow - S.prunedAt < 60 then return end
  S.prunedAt = tnow
  local j = journal()
  local t, list = now(), {}
  for name, s in pairs(j.sighted) do
    if type(s) ~= "table" then j.sighted[name] = nil
    elseif not S.matters(name) then
      if t - n0(s.l or s.f) > S.FORGET_DAYS * 86400 then j.sighted[name], j.trace[name] = nil, nil
      else list[#list + 1] = { name, n0(s.d), n0(s.l) } end
    end
  end
  local count = 0
  for _ in pairs(j.sighted) do count = count + 1 end
  if count <= S.SEEN_MAX then return end
  table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
  for i = 1, math.min(#list, count - S.SEEN_MAX) do j.sighted[list[i][1]], j.trace[list[i][1]] = nil, nil end
end

----------------------------------------------------------------------------
-- Bonds
----------------------------------------------------------------------------
local BOND_LINES = {
  [3] = { "%who% became an ally on the road in %zone%", "Somewhere in %zone%, %who% stopped being a stranger and became an ally" },
  [4] = { "%who% is a true companion now: the bond was sealed in %zone%", "In %zone% you realised %who% had become a companion" },
  [5] = { "%who% and you are sworn friends now. %zone% saw it happen", "Sworn friends: %who% has earned that name, and so have you" },
}
function S.seedBonds()
  local j = journal()
  if j.bondSeeded then return end
  local names = {}
  for _, k in ipairs({ "pals", "people", "fellows" }) do for name in pairs(j[k]) do names[name] = true end end
  for name in pairs(names) do j.bonds[name] = (S.bond(name)) end
  j.bondSeeded = true
end
function S.checkBond(name, quiet)
  name = short(name)
  if not name or J.isForgotten(name) then return end
  local j = journal()
  S.seedBonds()
  local rank, bondName = S.bond(name)
  local old = n0(j.bonds[name])
  if old == 0 then j.bonds[name] = rank; old = rank; if rank <= 2 then return end end
  if rank <= old then return end
  j.bonds[name] = rank
  if quiet or rank < 3 then return end
  local who = plain(name)
  J.add("bond", fill(BOND_LINES[rank], who .. rank, { who = who, zone = zone() }), "Bond: " .. bondName, { who = name })
  S.card("A BOND GROWS", Co_name(name) .. " is now your " .. bondName, {
    { J.ICON.bond, "Bond", bondName },
    { J.ICON.pal, "Together", J.draw and J.draw.duration(n0(type(j.pals[name]) == "table" and j.pals[name].seconds)) or "" } }, name)
end

----------------------------------------------------------------------------
-- Fellowships (the same 2+ party members with you)
----------------------------------------------------------------------------
-- Names: many styles, picked by a hash of the band's key (and its re-roll count), so a band keeps
-- its name and two bands rarely share one. What the band did (deaths, wipes, bosses, quests), where
-- it formed and its classes give some styles their words; about a third are meant to be silly.
local ADJ = { "Ashen", "Wandering", "Iron", "Silver", "Ember", "Patient", "Lucky", "Quiet", "Stormy", "Gilded", "Mossy", "Hollow",
  "Lantern", "Brave", "Long Road", "Copper", "Crimson", "Golden", "Restless", "Weathered", "Howling", "Unbroken", "Starlit",
  "Thorned", "Northern", "Sworn", "Last Light", "Ironbound", "Dawnward", "Grey", "Salted", "Wild", "Bright", "Dusty", "Merry",
  "Valiant", "Distant", "Burning", "Midnight", "Green", "Oaken", "Rusted", "Stubborn", "Kindled", "Faithful", "Errant" }
local NOUN = { "Company", "Wayfarers", "Oath", "Pact", "Band", "Circle", "Hearth", "Lanterns", "Banner", "Shields", "Compass",
  "Kettle", "Vanguard", "Wardens", "Riders", "Brotherhood", "Order", "Fellowship", "Watch", "Host", "Covenant", "Rangers",
  "Blades", "Wolves", "Ravens", "Hounds", "Guard", "Accord", "League", "Crew", "Society", "Lodge", "Caravan", "Expedition" ,
  "Troupe", "Muster", "Cohort", "Fireside" }
-- a pair (you and one other) gets a pair's name
local PAIR = { "Pair", "Twin Blades", "Duo", "Partners", "Matched Swords", "Kindred", "Twin Stars", "Shared Fire", "Bookends",
  "Odd Couple", "Twin Flames", "Twins", "Companions", "Shadows", "Sworn Pair", "Riders", "Lanterns" }
local OF = { "Order", "Brotherhood", "Keepers", "Knights", "Guild", "Circle", "Sons and Daughters", "Society", "Wardens", "Friends",
  "League", "Company" }
local OF_THING = { "Rusty Kettle", "Lost Boot", "Broken Lance", "Last Candle", "Open Road", "Silver Spoon", "Leaky Tent",
  "Second Breakfast", "Burnt Toast", "Long Night", "Wandering Star", "Empty Purse", "Crooked Signpost", "Muddy Cloak",
  "Cold Campfire", "Bent Sword", "Lucky Coin", "Shared Flask", "Torn Map", "Howling Wind", "Quiet Dawn" ,
  "Soggy Map", "Missing Spoon", "Second Wind", "Stolen Pie", "Wobbly Bridge", "Patched Cloak" }
-- one word for each class, for names built from who is in the band
local CLASS_WORD = { WARRIOR = "Shield", PALADIN = "Hammer", HUNTER = "Arrow", ROGUE = "Dagger", PRIEST = "Candle",
  SHAMAN = "Totem", MAGE = "Spark", WARLOCK = "Shadow", DRUID = "Antler", DEATHKNIGHT = "Rune", MONK = "Fist" }
local CLASS_MANY = { WARRIOR = { "Too Many Warriors", "The Shield Wall", "The Charge Brigade" },
  PALADIN = { "The Bubble Brigade", "Hammers All Round", "The Shining Company" },
  HUNTER = { "The Pet Parade", "Arrows for Days", "The Hunters' Lodge" },
  ROGUE = { "Nobody Saw Us", "The Shady Bunch", "The Stab Club" },
  PRIEST = { "The Candle Choir", "Too Many Healers", "The Holy Huddle" },
  SHAMAN = { "The Totem Pole", "The Storm Callers", "Totems Everywhere" },
  MAGE = { "The Water Delivery Service", "Too Many Mages", "The Sheep Herders" },
  WARLOCK = { "The Shadow Book Club", "The Summoning Circle", "Soul Shard Hoarders" },
  DRUID = { "The Shapeshifters", "The Antler Assembly", "The Moonkin Union" } }
local HEALERS = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true, MONK = true }
-- silly names, any band
local FUNNY = { "The Accidental Pull Club", "Murloc Appreciation Society", "The Fashionably Late", "Pull Now, Ask Later",
  "The Lost and Found", "Ninjas of the Need Roll", "The Wrong Way Wayfarers", "Left Our Pets at Home",
  "The Mostly Harmless", "Snacks Before Bosses", "The Unpaid Interns", "Brave, Not Bright", "The Afk Auxiliary",
  "The Bag Space Problem", "We Brought Snacks", "Dinner Is In Five", "The Quest Log Is Full", "Loot Goblins Anonymous",
  "The Repair Bill Society", "Who Pulled That?", "Mount Up Eventually", "The Grey Item Hoarders", "Ask Me About Kobolds",
  "The Kodo Whisperers", "Professional Wanderers", "The Questionable Choices", "Lost Again, Thanks", "The Bread Givers",
  "One More Quest", "The Detour Society", "Run Back Regulars", "The Loot Rollers", "Ten Rats Later", "The Wrong Boar",
  "Bring Your Own Bandages", "The Slow Clap Society", "Fearless and Lost", "The Gnoll Hunting Club",
  "Kobold Candle Thieves", "The Ogre Fan Club", "Spiders, Why Spiders", "The Bear Necessities", "Please Stop Pulling",
  "The Last Minute Heroes", "Mostly Alive", "The Shiny Rock Brigade" ,
  "The Wrong Cave Company", "Snack Break Society", "We Thought It Was Friendly", "The Corpse Run Choir", "Pull Two, Pray", "The Hearthstone Hesitators", "Whose Pet Is That", "The Unread Quest Text Club", "Loot First, Questions Never", "The Mailbox Jumpers", "Hold My Ale", "The Sideways Map Readers", "Accidentally Heroic", "Bandages and Bad Ideas", "The Boar Liver Mystery", "Twelve Pelts, No Wolves" }
local PAIR_FUNNY = { "Partners in Grime", "Two Heads, No Map", "The Two of Us", "Loot Council of Two", "Me and This One",
  "Double Trouble", "Two Mounts, One Road", "The Buddy System", "Two Left Boots", "Twice the Trouble", "Odd Couple Inc",
  "The Tag Team", "Two Bad Ideas", "Tank and Spank", "Better Together, Mostly" ,
  "Two Idiots, One Map", "The Bickering Pair", "Left and Also Left", "Plan A and Plan Oops", "You Pull, I Panic", "The Shared Last Bandage", "Two Bags, No Space" }
local DEATHS = { "The Floor Inspectors", "The Corpse Run Club", "Spirit Healer Regulars", "The Graveyard Shift",
  "The Ghost Walkers", "Mostly Dead Company", "Frequent Fallers", "The Soul Shard Donors", "Lie Down Lodge",
  "The Run Back Society" ,
  "The Face-Down Fraternity", "Ghosts on a Budget", "The Spirit Healer's Pets" }
local WIPES = { "The Wipe Society", "Repair Bill Brigade", "Run It Back Club", "The Floor Tank Union", "One More Try",
  "The Wipe Recovery Crew", "Again, But Better", "Ready Check Failed" ,
  "The Ready Check Refusers", "Nobody Pressed Ready", "Wipe Club Gold Members" }
local BOSSES = { "The Bossbreakers", "The Crown Takers", "Doom of Dungeons", "The Final Pull", "The Last Boss Standing",
  "The Throne Knockers", "Lords of the Loot" ,
  "The Big Things Fall Club", "Boss Floor Inspectors" }
local QUESTS = { "The Errand Runners", "The Notice Board Guild", "Ten Wolf Pelts Later", "The Courier Company",
  "Every Quest, Always", "The Exclamation Points", "Turn-in Troupe" ,
  "The Exclamation Hunters", "Every Rat, Every Time", "The Fetch Brigade" }
local CLEAN = { "The Untouched", "Not a Scratch", "The Unfallen", "Nobody Died Today" ,
  "The Somehow Alive", "Spotless and Smug" }

local function nameHash(s)
  local h = 0
  for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000003 end
  return h
end
-- the band's classes, yours included: { TOKEN = count }, number of classes, number of people
local function bandClasses(key)
  local j = journal()
  local out, kinds, people = {}, 0, 0
  local function add(c)
    if type(c) ~= "string" or c == "" then return end
    c = c:upper():gsub("%s", "")
    if not out[c] then kinds = kinds + 1 end
    out[c] = (out[c] or 0) + 1
    people = people + 1
  end
  local _, mine = try(UnitClass, "player")
  add(mine)
  for _, n in ipairs(S.names(key)) do
    local pal, s, f = j.pals[n], j.sighted[n], j.fellows[n]
    add((type(pal) == "table" and pal.class) or (type(s) == "table" and s.c) or (type(f) == "table" and f.class) or nil)
  end
  return out, kinds, people
end
-- the first word of a land, kept short ("Elwynn Forest" = Elwynn), for "The Elwynn Wolves"
local function landWord(z)
  z = plain(z or "")
  if z == "" then return nil end
  local w = z:match("^The (%S+)") or z:match("^(%S+)")
  if not w or #w < 4 or #w > 12 then return nil end
  if w == "Stormwind" or w == "Orgrimmar" or #z <= 12 then w = z end
  if #w > 14 then return nil end
  return w
end
function S.autoName(key, g, roll)
  key = key or ""
  g = type(g) == "table" and g or (journal().fellowships[key])
  g = type(g) == "table" and g or {}
  roll = roll or n0(g.roll)
  local seed = key .. "#" .. roll
  local function pick(list, salt) return list[nameHash(seed .. salt) % #list + 1] end
  local pair = not key:find(",", 1, true)
  local classes, kinds, people = bandClasses(key)
  local styles = {}
  local function style(weight, fn) for _ = 1, weight do styles[#styles + 1] = fn end end
  -- the plain heraldic styles
  style(4, function() return "The " .. pick(ADJ, "a") .. " " .. pick(pair and PAIR or NOUN, "n") end)
  style(2, function() return pick(OF, "o") .. " of the " .. pick(OF_THING, "t") end)
  -- where it formed: "The Westfall Wayfarers", the noun starting with the land's letter when one does
  local land = landWord(g.fz or zone())
  if land then
    style(2, function()
      local first, same = land:sub(1, 1), {}
      for _, n in ipairs(NOUN) do if n:sub(1, 1) == first then same[#same + 1] = n end end
      return "The " .. land .. " " .. pick(#same > 0 and same or NOUN, "z")
    end)
  end
  -- who is in it
  local tokens = {}
  for c in pairs(classes) do if CLASS_WORD[c] then tokens[#tokens + 1] = c end end
  table.sort(tokens)
  if #tokens >= 2 then
    style(2, function()
      local i = nameHash(seed .. "c1") % #tokens
      local a, b = tokens[i + 1], tokens[(i + 1 + nameHash(seed .. "c2") % (#tokens - 1)) % #tokens + 1]
      return "The " .. CLASS_WORD[a] .. " and " .. CLASS_WORD[b]
    end)
  end
  if #tokens == 1 and people >= 2 and CLASS_MANY[tokens[1]] then
    style(4, function() return pick(CLASS_MANY[tokens[1]], "m") end)
  end
  local healer = false
  for c in pairs(classes) do if HEALERS[c] then healer = true end end
  if people >= 3 and #tokens == kinds and not healer then
    style(3, function() return pick({ "The No Healer Club", "Bandages Required", "Who Needs Healers?", "The Potion Drinkers" }, "h") end)
  end
  -- what it did
  if n0(g.deaths) >= 3 then style(4, function() return pick(DEATHS, "d") end) end
  if n0(g.wipes) >= 2 then style(4, function() return pick(WIPES, "w") end) end
  if n0(g.bosses) >= 2 then style(3, function() return pick(BOSSES, "b") end) end
  if n0(g.quests) >= 15 then style(2, function() return pick(QUESTS, "q") end) end
  if n0(g.deaths) == 0 and n0(g.secs) >= 3600 then style(1, function() return pick(CLEAN, "u") end) end
  -- and the silly ones
  style(4, function() return pick(pair and PAIR_FUNNY or FUNNY, "f") end)
  if pair then style(1, function() return pick(FUNNY, "f2") end) end
  for try2 = 0, 4 do
    local fn = styles[nameHash(seed .. "s" .. try2) % #styles + 1]
    local ok, name = pcall(fn)
    name = ok and type(name) == "string" and plain(name) or nil
    if name and #name >= 3 and #name <= 32 then return name end
  end
  return "The " .. pick(ADJ, "a") .. " " .. pick(pair and PAIR or NOUN, "n")
end
-- A new name for a band (Roll a new name): the next roll, kept as its name.
function S.rerollName(key)
  local g = journal().fellowships[key]
  if type(g) ~= "table" then return false, "That fellowship is gone." end
  local old = S.fellowshipName(g, key)
  local name
  for _ = 1, 6 do
    g.roll = n0(g.roll) + 1
    name = S.autoName(key, g, g.roll)
    if name ~= old then break end
  end
  return S.rename(key, name)
end
-- The fellowship's key: the sorted names of the party with you (one name for a pair).
function S.groupKey(list)
  local names = {}
  for _, p in ipairs(list) do names[#names + 1] = type(p) == "table" and p.name or p end
  if #names < 1 then return nil end
  table.sort(names)
  return table.concat(names, ","), names
end
function S.fellowshipName(g, key) return plain(g.named or g.auto or S.autoName(key or "")) end

local function names(key)
  local out = {}
  for n in tostring(key):gmatch("[^,]+") do out[#out + 1] = n end
  return out
end
S.names = names
function S.listText(list)
  local out = {}
  for i, n in ipairs(list) do out[i] = Co_name(n) end
  if #out <= 1 then return out[1] or "" end
  return table.concat(out, ", ", 1, #out - 1) .. " and " .. out[#out]
end

local function groupTick(list)
  local key = S.groupKey(list)
  if not key then return end
  local j = journal()
  if j.disbanded[key] then return end
  local g = j.fellowships[key]
  if type(g) ~= "table" then
    g = { first = now(), secs = 0, days = 0 }
    j.fellowships[key] = g
    local count, weakest, least = 0, nil, nil
    for k, r in pairs(j.fellowships) do
      count = count + 1
      if not r.formed and k ~= key and (not least or n0(r.secs) < least) then weakest, least = k, n0(r.secs) end
    end
    if count > 40 and weakest then j.fellowships[weakest] = nil end
  end
  g.secs, g.last = n0(g.secs) + 5, now()
  local d = day()
  if g.ld ~= d then
    g.ld, g.days = d, n0(g.days) + 1
    -- the days you were together, for its calendar (the last S.DAYS_KEPT)
    if type(g.dl) ~= "table" then g.dl = {} end
    g.dl[#g.dl + 1] = d
    while #g.dl > S.DAYS_KEPT do table.remove(g.dl, 1) end
  end
  -- the lands you walked together, by time
  local _, land = J.here()
  if land then
    if type(g.zones) ~= "table" then g.zones = {} end
    land = plain(land)
    if g.zones[land] or S.countKeys(g.zones) < 24 then g.zones[land] = n0(g.zones[land]) + 5 end
  end
  if not g.formed and (g.secs >= S.FORM_SECS or (n0(g.days) >= 2 and g.secs >= 600)) then
    g.formed = now()
    g.fz, g.fl = zone(), J.level()
    g.auto = g.auto or S.autoName(key, g)
    local list2 = names(key)
    local e = J.add("fellowship", fill({ "%who% and you rode together long enough to earn a name: %name%",
      "A fellowship was born in %zone%: %who% and you, now %name%" }, key, { who = S.listText(list2), name = g.auto, zone = zone() }),
      "Fellowship", nil)
    if type(e) == "table" then e.with = key end
    S.card("A FELLOWSHIP IS BORN", g.auto, { { J.ICON.fellowship, "With", S.listText(list2) },
      { J.ICON.pal, "Together", J.draw and J.draw.duration(g.secs) or "" } })
  end
  if g.formed then S.bandMilestone(key, g) end
end

-- Milestones: hours and days together, once each, as moments of the fellowship.
S.BAND_HOURS = { 1, 5, 10, 25, 50, 100, 250 }
S.BAND_DAYS = { 3, 7, 14, 30, 60 }
local function passed(list, v)
  local best
  for _, m in ipairs(list) do if v >= m then best = m end end
  return best
end
function S.bandMilestone(key, g)
  local h = passed(S.BAND_HOURS, n0(g.secs) / 3600)
  local d = passed(S.BAND_DAYS, n0(g.days))
  if type(g.marks) ~= "table" then
    -- an older fellowship starts from where it stands, without a flood of moments
    g.marks = { h = h, d = d }
    return
  end
  local fname = S.fellowshipName(g, key)
  local who = S.listText(names(key))
  local said
  if h and h ~= g.marks.h and h > n0(g.marks.h) then
    g.marks.h = h
    local hours = h == 1 and "an hour" or (h .. " hours")
    local e = J.add("fellowship", fill({ "%name% has spent %hours% on the road together", "%hours% together now: %name%, with %who%",
      "%name% marked %hours% side by side in %zone%", "%hours% of %name%, and still nobody agrees on the route",
      "%name% passed %hours% together in %zone%; the jokes are getting older, the company isn't",
      "%hours% on the road for %name%. Somebody still owes somebody a drink" }, key .. "h" .. h, { name = fname, hours = hours, who = who, zone = zone() }),
      "Fellowship milestone", nil)
    if type(e) == "table" then e.with = key end
    said = { "A FELLOWSHIP MILESTONE", fname .. ": " .. hours .. " together" }
  end
  if d and d ~= g.marks.d and d > n0(g.marks.d) then
    g.marks.d = d
    local e = J.add("fellowship", fill({ "%name% met on %days% different days now", "Day after day: %name% has ridden out on %days% days",
      "%days% days of %name%, and counting", "%name% turned up for each other on %days% different days. That's a habit now",
      "%days% days of %name%: same faces, new trouble" }, key .. "d" .. d, { name = fname, days = d }), "Fellowship milestone", nil)
    if type(e) == "table" then e.with = key end
    said = said or { "A FELLOWSHIP MILESTONE", fname .. ": " .. d .. " days together" }
  end
  if said then S.card(said[1], said[2], { { J.ICON.fellowship, "With", who } }) end
end

-- Disband: the fellowship leaves the book and won't form again from the same company.
function S.disband(key)
  local j = journal()
  local g = j.fellowships[key]
  if type(g) ~= "table" then return false end
  local fname = S.fellowshipName(g, key)
  j.fellowships[key] = nil
  j.disbanded[key] = now()
  for i = #j.events, 1, -1 do
    local e = j.events[i]
    if type(e) == "table" and e.k == "fellowship" and e.with == key then table.remove(j.events, i) end
  end
  ns.sayAs("journey", fname .. " is disbanded: it is out of your journal and won't form again with the same company.")
  return true
end
function S.disbandedCount() return S.countKeys(journal().disbanded) end
-- Let disbanded fellowships form again (from nothing).
function S.undisbandAll()
  local j = journal()
  for k in pairs(j.disbanded) do j.disbanded[k] = nil end
end

function S.setMotto(key, text)
  local g = journal().fellowships[key]
  if type(g) ~= "table" then return false, "That fellowship is gone." end
  text = plain(text):gsub("[%c;]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if text == "" then g.motto = nil; return true end
  if #text < 3 or #text > 60 then return false, "A motto takes 3 to 60 characters (this one has " .. #text .. ")." end
  g.motto = text
  return true
end
function S.togglePin(key)
  local g = journal().fellowships[key]
  if type(g) ~= "table" then return false end
  g.pinned = (not g.pinned) and now() or nil
  return true
end

function S.rename(key, text)
  local g = journal().fellowships[key]
  if type(g) ~= "table" then return false, "That fellowship is gone." end
  text = plain(text):gsub("[%c;]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if text == "" then g.named = nil; return true end
  if #text < 3 or #text > 32 then return false, "A name takes 3 to 32 characters (this one has " .. #text .. ")." end
  g.named = text
  g.offered = nil
  S.shareName(key, text)
  return true
end

-- The fellowship key as the other one sees it: their key, without them, with the sender.
function S.keyFrom(theirKey, from)
  local list = { from }
  local mine = me()
  for _, n in ipairs(names(theirKey)) do
    n = S.knownName(n)
    if n ~= mine and firstName(n) ~= firstName(mine) then list[#list + 1] = n end
  end
  return (S.groupKey(list))
end
-- Members of this fellowship in your party right now.
function S.bandHere(key)
  local party, out = Co_party(), {}
  for _, n in ipairs(names(key)) do if party[n] then out[#out + 1] = n end end
  return out
end

-- Fellowships, the most time together first: { key, g, names }.
function S.fellowships(all)
  local out = {}
  for key, g in pairs(journal().fellowships) do
    if type(g) == "table" and (all or g.formed) then out[#out + 1] = { key = key, g = g, names = names(key) } end
  end
  table.sort(out, function(a, b)
    if (a.g.pinned and 1 or 0) ~= (b.g.pinned and 1 or 0) then return a.g.pinned ~= nil end
    if n0(a.g.secs) ~= n0(b.g.secs) then return n0(a.g.secs) > n0(b.g.secs) end return a.key < b.key end)
  return out
end

----------------------------------------------------------------------------
-- Moments: who saw them, portraits, fellowships, campfires, battlegrounds
----------------------------------------------------------------------------
local function withSet(e)
  local set = {}
  if type(e.with) == "string" then for n in e.with:gmatch("[^,]+") do set[n] = true end end
  return set
end

local function portrait(e)
  local list = S.party()
  if #list == 0 then return end
  local j = journal()
  local _, class = try(UnitClass, "player")
  local who = {}
  for _, p in ipairs(list) do who[#who + 1] = { n = p.name, c = p.class, l = p.level } end
  local what = e.k == "level" and ("Level " .. (e.l or J.level() or "?")) or plain(e.d or e.s)
  table.insert(j.portraits, { t = e.t, k = e.k, w = what, z = zone(), l = J.level(), c = class, who = who })
  while #j.portraits > S.PORTRAITS_MAX do table.remove(j.portraits, 1) end
  e.pt = e.t
  if ns.db().journeyScreenshots and type(Screenshot) == "function" then
    ns.after(0.8, function() pcall(Screenshot) end)
  end
end

local function battleground(e)
  local n = num(try(GetNumBattlefieldScores)) or 0
  if n <= 0 then return end
  local mine = (select(1, try(UnitFactionGroup, "player"))) == "Horde" and 0 or 1
  local j, self = journal(), me()
  local done = 0
  for i = 1, math.min(80, n) do
    local name, faction, class
    local info = C_PvP and C_PvP.GetScoreInfo and try(C_PvP.GetScoreInfo, i)
    if type(info) == "table" then
      name, faction, class = info.name, info.faction, info.classToken
    else
      local r = { try(GetBattlefieldScore, i) }
      name, faction = r[1], r[6]
      for k = 7, #r do if type(r[k]) == "string" and r[k]:match("^%u+$") then class = r[k] end end
    end
    name = short(name)
    if name and name ~= self and not isMe(name) and not J.isForgotten(name) and done < 40 then
      done = done + 1
      local s = j.sighted[name]
      if type(s) ~= "table" then s = { f = now(), n = 0, d = 0 }; j.sighted[name] = s end
      s.l, s.c = now(), class or s.c
      if num(faction) == mine then s.bgw = n0(s.bgw) + 1 else s.bgv = n0(s.bgv) + 1 end
    end
  end
  S.prune()
end

local function campfire(e)
  local list = S.nearby()
  if #list == 0 then return end
  local partySet = Co_party()
  local j = journal()
  for _, name in ipairs(list) do
    if partySet[name] or S.inBook(name) then person(name, "camp")
    else
      local s = j.sighted[name]
      if type(s) == "table" then s.camp = n0(s.camp) + 1 end
    end
  end
  e.with = table.concat(list, ",")
end

local function moment(e)
  if type(e) ~= "table" then return end
  if e.k == "camp" then campfire(e) end
  if e.k == "bg" then battleground(e) end
  if (e.k == "level" or e.k == "boss") then portrait(e) end
  local set = withSet(e)
  local key = S.groupKey((function() local l = {}; for n in pairs(set) do l[#l + 1] = n end; return l end)())
  local field = S.GROUP_COUNTS[e.k]
  local g = key and journal().fellowships[key]
  if field and type(g) == "table" then g[field] = n0(g[field]) + 1 end
  for n in pairs(set) do S.checkBond(n) end
  if type(e.who) == "string" and e.k ~= "bond" and e.k ~= "reunion" then S.checkBond(e.who) end
end
do
  local add = J.add
  J.add = function(kind, text, detail, extra)
    local e = add(kind, text, detail, extra)
    if type(e) == "table" then
      local ok, err = pcall(moment, e)
      if not ok and not S.errored then S.errored = true; ns.sayAs("journey", "journey social error: " .. plain(err)) end
    end
    return e
  end
end

----------------------------------------------------------------------------
-- Deaths: who saw it, who tried to save you, who killed you
----------------------------------------------------------------------------
local heals = {} -- name -> GetTime of their last healing cast
local HEAL_WORDS = { "heal", "renew", "rejuvenation", "regrowth", "holy light", "flash of light", "power word: shield", "lay on hands",
  "healing", "mending", "blessing of protection", "divine intervention", "swiftmend", "holy shock" }
local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) end
S.secret = secret
-- Forever hides other players' casts from addons: a secret spell ID or name counts as no spell.
function S.isHeal(spell)
  if secret(spell) then return false end
  spell = type(spell) == "string" and spell:lower() or ""
  for _, w in ipairs(HEAL_WORDS) do if spell:find(w, 1, true) then return true end end
  return false
end
local function partyCast(unit, _, spellID)
  if type(unit) ~= "string" or not unit:match("^party%d$") then return end
  if secret(spellID) then return end
  local name = short((try(UnitName, unit)))
  if not name then return end
  local spell = C_Spell and C_Spell.GetSpellName and try(C_Spell.GetSpellName, spellID)
  if secret(spell) then return end
  if not spell and GetSpellInfo then spell = try(GetSpellInfo, spellID) end
  if S.isHeal(not secret(spell) and ns.enSpell(spell, spellID) or nil) then heals[name] = GetTime() end
end

local function died()
  local j = journal()
  local e
  for i = #j.events, math.max(1, #j.events - 5), -1 do
    local x = j.events[i]
    if x.k == "death" and now() - n0(x.t) <= 3 then e = x; break end
  end
  local saw = S.nearby()
  local partySet = Co_party()
  local tried = {}
  for _, name in ipairs(saw) do
    if partySet[name] or S.inBook(name) then person(name, "witness")
    else
      local s = j.sighted[name]
      if type(s) == "table" then s.wit = n0(s.wit) + 1 end
    end
    if heals[name] and GetTime() - heals[name] <= 8 then tried[#tried + 1] = name; person(name, "saved") end
  end
  if e then
    if #saw > 0 then e.saw = table.concat(saw, ",") end
    if #tried > 0 then
      e.tried = table.concat(tried, ",")
      e.d = (e.d and (e.d .. "  -  ") or "") .. S.listText(tried) .. " tried to save you"
    end
    if e.pvp and type(e.who) == "string" then
      local p = person(e.who, "killedMe")
      local s = j.sighted[e.who]
      if p and type(s) ~= "table" then j.sighted[e.who] = { f = now(), l = now(), n = 1, d = 1, ld = day() } end
    end
  end
  heals = {}
end

local function honorKill(text)
  if J.inInstance() then return end
  local read = J.tales and J.tales.read
  local a = read and read(text, "COMBATLOG_HONORGAIN", "%s dies, honorable kill Rank: %s (Estimated Honor Points: %d)")
  local victim = short(a and a[1] or (type(text) == "string" and text:match("^(.-) dies")))
  if not victim or J.isForgotten(victim) then return end
  local j = journal()
  local s = j.sighted[victim]
  if type(s) ~= "table" then s = { f = now(), n = 0, d = 0 }; j.sighted[victim] = s end
  s.l, s.slain = now(), n0(s.slain) + 1
end

----------------------------------------------------------------------------
-- Whispers: a conversation counts once both of you spoke (spam gets no reply)
----------------------------------------------------------------------------
local talk = {}
function S.whisper(sender, incoming, flag)
  if flag == "GM" or flag == "DEV" then return end
  local name = short(sender)
  if not name or isMe(name) or J.isForgotten(name) then return end
  if incoming then S.remindNote(name, "whisper") end
  local t = now()
  local w = talk[name] or {}
  talk[name] = w
  if incoming then w.inAt = t else w.outAt = t end
  if not (w.inAt and w.outAt) or math.abs(w.inAt - w.outAt) > 600 then return end
  if w.counted and t - w.counted < 1800 then return end
  w.counted = t
  local p = person(name, "whispers")
  if not p then return end
  S.trace(name, 1)
  if p.whispers == 1 then
    local who = plain(name)
    J.add("whisper", fill({ "Traded your first whispered words with %who% in %zone%", "%who% and you spoke for the first time, in whispers, in %zone%" },
      who, { who = who, zone = zone() }), "Whispers", { who = name })
  else
    S.checkBond(name)
  end
end

----------------------------------------------------------------------------
-- Adding, tagging, notes and forgetting
----------------------------------------------------------------------------
function S.add(name, unit)
  name = short(name)
  if name then name = name:gsub("^%s+", ""):gsub("%s+$", "") end
  if not name or name == "" then return false, "Give a name, or target a player." end
  if not name:match("^[^%d%p%s][^%d%s]*$") or #name > 24 then return false, "\"" .. plain(name) .. "\" isn't a character name." end
  name = name:sub(1, 1):upper() .. name:sub(2)
  if isMe(name) then return false, "That's you." end
  local j = journal()
  j.forgotten[name] = nil
  local p = person(name)
  p.added = p.added or now()
  local info = unit and unitInfo(unit)
  if info then
    local s = j.sighted[name]
    if type(s) ~= "table" then s = { f = now(), n = 1, d = 1, ld = day(), l = now() }; j.sighted[name] = s end
    remember(s, info)
    S.trace(name, 1)
  end
  if J.companions then J.companions.select(name) end
  ns.sayAs("journey", Co_name(name) .. " is in your journey now: Journey > Companions has their page, tags and notes.")
  if ns.refreshTab then ns.refreshTab("journey") end
  return true
end

function S.addTarget()
  local info = unitInfo("target")
  if not info then ns.sayAs("journey", "Target a player to add them to your journey."); return false end
  return S.add(info.name, "target")
end

----------------------------------------------------------------------------
-- Your note at work: on their tooltip, and a reminder when they turn up
----------------------------------------------------------------------------
-- journey.noteRemind[name] = t: "Remind me when I see them" (a card when they come near, join you or
-- whisper). Without it the note still shows on their tooltip and in chat when they join your party.
local reminded = {}
S.reminded = reminded
function S.noteRemind(name)
  local r = journal().noteRemind
  return name ~= nil and r[name] ~= nil
end
function S.setNoteRemind(name, on)
  if not name then return end
  journal().noteRemind[name] = on and now() or nil
end
local REMIND_HOW = { party = " joined your party", whisper = " whispered you", seen = " is nearby", target = " is your target" }
-- Once a session per person: a chat line (always when they join you) and, with the reminder on, a card.
function S.remindNote(name, how)
  local Co = J.companions
  local note = Co and Co.note(name)
  if not note or reminded[firstName(name) or name] then return false end
  local remind = S.noteRemind(name) or (Co.noteKey and S.noteRemind(Co.noteKey(name)))
  if not remind and how ~= "party" then return false end
  reminded[firstName(name) or name] = true
  ns.sayAs("journey", "Your note on " .. Co_name(name) .. ": \"" .. note .. "\"")
  if remind then
    local _, bondName = S.bond(name)
    S.card("YOUR NOTE ON " .. Co_name(name):upper(), Co_name(name) .. (REMIND_HOW[how] or " is here"),
      { { J.ICON.signed, "", note }, { J.ICON.bond, "Your bond", bondName } }, name)
  end
  return true
end

-- The lines a player's tooltip gets: your bond and time together, your tags, your note.
function S.tooltipLines(name)
  name = short(name)
  if not name or isMe(name) or J.isForgotten(name) or ns.db().noJourneyTooltip then return nil end
  local Co = J.companions
  local note = Co and Co.note(name)
  if not note and not S.inBook(name) then return nil end
  local j = journal()
  local _, bondName = S.bond(name)
  local bits = { bondName }
  local pal = j.pals[name]
  local secs = type(pal) == "table" and n0(pal.seconds) or 0
  if secs >= 60 and J.draw and J.draw.duration then bits[#bits + 1] = J.draw.duration(secs) .. " together" end
  local tags = S.tagList(name)
  if #tags > 0 then bits[#bits + 1] = table.concat(tags, ", ") end
  local out = { "Your journey: " .. table.concat(bits, ", ") }
  if note then out[#out + 1] = "\"" .. note .. "\"" end
  return out
end
local tipSeen = setmetatable({}, { __mode = "k" })
local function unitTip(tip)
  if type(tip) ~= "table" or not tip.GetUnit then return end
  local ok, _, unit = pcall(tip.GetUnit, tip)
  if not ok or type(unit) ~= "string" then return end
  if type(issecretvalue) == "function" and issecretvalue(unit) then return end
  if try(UnitIsPlayer, unit) ~= true then return end
  local name = short((try(UnitName, unit)))
  local lines = name and S.tooltipLines(name)
  if not lines then return end
  -- never a field on the game's tooltip (a value written by addon code taints it), only our own table
  local at = GetTime()
  if tipSeen[tip] == name .. "@" .. tostring(at) then return end
  tipSeen[tip] = name .. "@" .. tostring(at)
  for i, l in ipairs(lines) do
    if i == 1 then tip:AddLine(l, 0.85, 0.7, 0.35) else tip:AddLine(l, 1, 0.92, 0.7, true) end
  end
  -- the game shows and sizes the tooltip after a data post-call; only the old OnTooltipSetUnit hook
  -- has to (Show from addon code runs the tooltip's own OnShow scripts tainted)
  if S.tooltipHook == "script" and tip.Show then pcall(tip.Show, tip) end
end
S.unitTip = unitTip

function S.toggleTag(name, tag)
  local j = journal()
  local t = j.tags[name]
  if type(t) ~= "table" then t = {}; j.tags[name] = t end
  t[tag] = not t[tag] or nil
  if not next(t) then j.tags[name] = nil end
  if t[tag] then person(name); S.checkBond(name) end
end
function S.tagList(name)
  local out = {}
  for _, tag in ipairs(S.TAGS) do if S.tagged(name, tag) then out[#out + 1] = tag end end
  return out
end

function S.diary(name)
  local d = journal().diary[name]
  return type(d) == "table" and d or {}
end
function S.addEntry(name, text)
  text = plain(text):gsub("[%c]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if text == "" then return false, "Write a few words first." end
  if #text > 200 then return false, "An entry holds up to 200 characters (this one has " .. #text .. ")." end
  local j = journal()
  local d = j.diary[name]
  if type(d) ~= "table" then d = {}; j.diary[name] = d end
  table.insert(d, 1, { t = now(), s = text, l = J.level(), z = zone() })
  while #d > S.DIARY_MAX do table.remove(d) end
  person(name)
  return true
end
function S.removeEntry(name, i)
  local d = journal().diary[name]
  if type(d) == "table" and d[i] then table.remove(d, i) end
  if type(d) == "table" and #d == 0 then journal().diary[name] = nil end
end

-- Take someone out of the journal: their records, notes, tags and the moments that name them.
-- Every record of a name (and of the same first name: a surname the game sometimes gives), so nothing
-- the book shows still names them. Also used at login to clear what slipped in (you, or someone you removed).
local function scrub(j, match, removeMoments)
  for _, k in ipairs({ "pals", "fellows", "people", "sighted", "trace", "tags", "diary", "bonds", "signatures", "wrote", "memories", "notes" }) do
    if type(j[k]) == "table" then
      for n in pairs(j[k]) do if match(n) then j[k][n] = nil end end
    end
  end
  for _, t in ipairs({ "fellowships", "disbanded" }) do
    if type(j[t]) == "table" then
      for key in pairs(j[t]) do
        for n in key:gmatch("[^,]+") do if match(n) then j[t][key] = nil; break end end
      end
    end
  end
  for k in pairs(j.anniv) do if match(k:match("^(.-):") or k) then j.anniv[k] = nil end end
  local function strip(list)
    if type(list) ~= "string" then return list end
    local keep = {}
    for n in list:gmatch("[^,]+") do if not match(n) then keep[#keep + 1] = n end end
    return #keep > 0 and table.concat(keep, ",") or nil
  end
  local events = j.events
  for i = #events, 1, -1 do
    local e = events[i]
    if type(e) == "table" then
      if removeMoments and type(e.who) == "string" and match(e.who) and e.k ~= "death" and e.k ~= "pvp" then table.remove(events, i)
      else e.with, e.saw, e.tried = strip(e.with), strip(e.saw), strip(e.tried) end
    end
  end
  for _, p in ipairs(j.portraits) do
    for i = #(p.who or {}), 1, -1 do if match(p.who[i].n) then table.remove(p.who, i) end end
  end
end
S.scrub = scrub

-- At login: you never appear as someone you met, and a removed name (any form of it) stays removed.
function S.tidy()
  local j = journal()
  local gone = {}
  for k in pairs(j.forgotten) do local f = firstName(k); if f then gone[f] = true end end
  scrub(j, function(n) return J.isMe(n) or gone[firstName(n) or ""] == true end, false)
end

function S.forget(name)
  name = short(name)
  if not name then return end
  local j = journal()
  local first = firstName(name)
  scrub(j, function(n) return firstName(n) == first end, true)
  j.forgotten[name] = now()
  J.version = (J.version or 0) + 1
  if J.companions and J.companions.chosen() == name then J.companions.select(nil) end
end

----------------------------------------------------------------------------
-- Anniversaries and faces you miss
----------------------------------------------------------------------------
-- Written in the book only, never a card (Michael, 2026-12-30: they kept popping up while he played).
-- One a person: records under their first name and their full name are the same person.
function S.anniversaries()
  local j = journal()
  local out, told = {}, {}
  for k in pairs(j.anniv) do
    local who, days = tostring(k):match("^(.-):(%d+)$")
    if who then told[(firstName(who) or who) .. ":" .. days] = true end
  end
  for name in pairs(j.pals) do out[name] = true end
  for name in pairs(j.people) do out[name] = true end
  for name in pairs(out) do
    local met = S.firstMet(name)
    local rank = S.bond(name)
    if met and rank >= 2 and not J.isForgotten(name) then
      local days = math.floor((now() - met) / 86400)
      for _, m in ipairs(S.ANNIV) do
        local key = (firstName(name) or name) .. ":" .. m[1]
        if days >= m[1] and days - m[1] <= 3 and not told[key] then
          j.anniv[key], told[key] = now(), true
          local who = plain(name)
          local line = fill({ "It has been %span% since you first met %who%", "%span% ago today, %who% walked into your story" },
            key, { span = m[2], who = who })
          J.add("anniversary", (line:gsub("^%l", string.upper)), "Anniversary", { who = name })
        end
      end
    end
  end
end

-- Allies and closer you haven't seen in S.MISS_DAYS: { { name, days, rank } }, closest bond first.
function S.missed()
  local j = journal()
  local out, seenName = {}, {}
  for _, k in ipairs({ "pals", "people" }) do
    for name in pairs(j[k]) do
      if not seenName[name] and not J.isForgotten(name) then
        seenName[name] = true
        local rank = S.bond(name)
        local last = S.lastContact(name)
        if rank >= 3 and last and now() - last >= S.MISS_DAYS * 86400 then
          out[#out + 1] = { name = name, days = math.floor((now() - last) / 86400), rank = rank }
        end
      end
    end
  end
  table.sort(out, function(a, b) if a.rank ~= b.rank then return a.rank > b.rank end return a.days < b.days end)
  return out
end
function S.missedLine(m) return "You haven't seen " .. Co_name(m.name) .. " in " .. m.days .. " days." end

----------------------------------------------------------------------------
-- Awards across your companions
----------------------------------------------------------------------------
S.AWARDS = {
  { "Road companion", "The most time together", "pal", function(j, n) return type(j.pals[n]) == "table" and n0(j.pals[n].seconds) or 0 end, "time",
    flavour = "The one whose footsteps you know best." },
  { "Guardian angel", "Raised you or tried to save you the most", "rez", function(j, n) local p = j.people[n] or {}; return n0(p.rez) + n0(p.saved) end,
    unit = { "rescue", "rescues" }, flavour = "Somebody has to keep you breathing." },
  { "Shield wall", "The most bosses brought down together", "boss", function(j, n) return n0((j.fellows[n] or {}).bosses) end,
    unit = { "boss", "bosses" }, flavour = "Stood beside you when the big ones came." },
  { "Errand partner", "The most quests turned in together", "quest", function(j, n) return n0((j.fellows[n] or {}).quests) end,
    unit = { "quest", "quests" }, flavour = "Every notice board, every reward, split down the middle." },
  { "Pen pal", "The most whispered conversations", "whisper", function(j, n) return n0((j.people[n] or {}).whispers) end,
    unit = { "talk", "talks" }, flavour = "Words across the world, one whisper at a time." },
  { "Trusted trader", "The most trades", "trade", function(j, n) return n0((j.people[n] or {}).trades) end,
    unit = { "trade", "trades" }, flavour = "Fair deals, and the odd gift." },
  { "Sparring partner", "The most duels", "duel", function(j, n) return n0((j.people[n] or {}).duels) end,
    unit = { "duel", "duels" }, flavour = "Iron sharpens iron." },
  { "Fellow sufferer", "Saw you fall or wipe the most", "death", function(j, n) local f = j.fellows[n] or {}; return n0(f.deaths) + n0(f.wipes) + n0((j.people[n] or {}).witness) end,
    unit = { "bad moment", "bad moments" }, flavour = "Was there for the worst of it, and stayed." },
  { "Familiar face", "Seen on the road on the most days", "reunion", function(j, n) return n0((j.sighted[n] or {}).d) end,
    unit = { "day seen", "days seen" }, flavour = "Always somewhere on the same road." },
  { "Globetrotter", "The most lands walked together", "zone", function(j, n) local c = 0; for _ in pairs((j.fellows[n] or {}).zones or {}) do c = c + 1 end; return c end,
    unit = { "land together", "lands together" }, flavour = "Map after map, side by side." },
  { "Campfire friend", "Shared the most campfires", "camp", function(j, n) return n0((j.people[n] or {}).camp) end,
    unit = { "fire", "fires" }, flavour = "Good stories need a fire and someone to hear them." },
  { "Nemesis", "Killed you the most", "pvp", function(j, n) return n0((j.people[n] or {}).killedMe) end,
    unit = { "kill", "kills" }, flavour = "Every story needs a villain." },
}
local function awardText(a, most)
  if a[5] == "time" then return J.draw and J.draw.duration(most) or tostring(most) end
  local u = a.unit or { "", "" }
  return most .. " " .. (most == 1 and u[1] or u[2])
end
-- Every award: { title, tip, flavour, icon, name, value, text, won }, won ones first in S.AWARDS order.
function S.awardCabinet()
  local j = journal()
  local everyone = {}
  for _, k in ipairs({ "pals", "people", "fellows", "sighted" }) do for name in pairs(j[k]) do everyone[name] = true end end
  local won, open = {}, {}
  for _, a in ipairs(S.AWARDS) do
    local best, most = nil, 0
    for name in pairs(everyone) do
      if not J.isForgotten(name) and not J.isMe(name) then
        local v = a[4](j, name)
        if v > most or (v == most and v > 0 and best and name < best) then best, most = name, v end
      end
    end
    local min = a[5] == "time" and 600 or 1
    local r = { title = a[1], tip = a[2], flavour = a.flavour, icon = J.ICON[a[3]] or J.ICON.pal }
    if best and most >= min then
      r.name, r.value, r.text, r.won = best, most, awardText(a, most), true
      won[#won + 1] = r
    else open[#open + 1] = r end
  end
  return won, open
end
-- { { title, tip, icon, name, value, text } } for the awards someone has won.
function S.awards()
  local won = S.awardCabinet()
  return won
end

----------------------------------------------------------------------------
-- Codex to Codex: titles, signatures, toasts, cheers
----------------------------------------------------------------------------
local asked, requests, toasted, gotToast, hiTo, cheered = {}, {}, {}, {}, {}, {}
S.asked, S.requests = asked, requests

----------------------------------------------------------------------------
-- Guarding against a flood: what another Codex may send you, and how often you may send
----------------------------------------------------------------------------
S.IN_BURST = 8        -- messages a sender may send at once
S.IN_REFILL = 15      -- seconds for one more
S.FLOOD_DROPS = 12    -- dropped messages before a sender is ignored for the session
S.CARD_GAP_SENDER = 120 -- seconds between two pop-up cards from the same player
S.CARD_HOUR = 10      -- pop-up cards from other players in an hour (the rest go to chat)
S.STRANGER_SEEN = 600 -- a whispered request from outside the party needs a face seen this recently
-- Your own buttons: seconds between two of the same to the same person, and how many an hour.
S.COOLDOWN = { sign = 60, toast = 600, thank = 300, memory = 120, band = 600, name = 60 }
S.HOURLY = { sign = 4, toast = 3, thank = 4, memory = 5, band = 3, name = 5 }
S.guard = { dropped = 0, blocked = 0, strangers = 0, cardsToChat = 0, flooded = 0 }
local bucket, flooded, cardFrom, cardHour = {}, {}, {}, {}
S.flooded = flooded
local ACKS = { QA = true, GA = true, TA = true, YA = true, MA = true, BA = true }
-- the requests a whisper from outside your party may carry
local REQUESTS = { SQ = true, TS = true, TY = true, MM = true }

-- Have you blocked this person's journal? (by first name, as every record)
function S.blocked(name)
  local b = journal().blocked
  name = short(name)
  if not name then return false end
  if b[name] then return true end
  local f = firstName(name)
  for k in pairs(b) do if firstName(k) == f then return true end end
  return false
end
function S.setBlocked(name, on)
  name = short(name)
  if not name then return end
  local b = journal().blocked
  if on then
    b[name] = now()
    flooded[name] = nil
  else
    local f = firstName(name)
    for k in pairs(b) do if firstName(k) == f then b[k] = nil end end
  end
end

-- May a message from this sender go through? Acknowledgements cost nothing (they only close what you
-- asked); everything else spends a token, and a sender who keeps going past the bucket is ignored.
local function admit(from, kind, channel)
  if S.blocked(from) then S.guard.blocked = S.guard.blocked + 1; return false end
  if flooded[from] then S.guard.dropped = S.guard.dropped + 1; return false end
  if ACKS[kind] then return true end
  if REQUESTS[kind] and channel == "WHISPER" and not Co_party()[from] then
    -- from outside the party: only someone in your book or a face you saw a moment ago
    local s = journal().sighted[from]
    local seen = type(s) == "table" and now() - n0(s.l) <= S.STRANGER_SEEN
    if not (S.inBook(from) or seen) then S.guard.strangers = S.guard.strangers + 1; return false end
  end
  local t = GetTime()
  local b = bucket[from]
  if not b then b = { tokens = S.IN_BURST, at = t, drops = 0 }; bucket[from] = b end
  b.tokens = math.min(S.IN_BURST, b.tokens + (t - b.at) / S.IN_REFILL)
  b.at = t
  if b.tokens < 1 then
    b.drops = b.drops + 1
    S.guard.dropped = S.guard.dropped + 1
    if b.drops >= S.FLOOD_DROPS then
      flooded[from] = true
      S.guard.flooded = S.guard.flooded + 1
      ns.sayAs("journey", Co_name(from) .. "'s journal is sending too much: ignoring it until you reload. (Their page has Ignore their journal.)")
    end
    return false
  end
  b.tokens = b.tokens - 1
  return true
end
S.admit = admit

-- A card from another player, within its budget; past it the card's words go to chat once.
local function cardIn(from, title, sub, rows, onClick, hint, urgent)
  local t = GetTime()
  while cardHour[1] and t - cardHour[1] > 3600 do table.remove(cardHour, 1) end
  -- someone waiting on you (a sign request) skips the gap, but still counts towards the hour
  if (not urgent and cardFrom[from] and t - cardFrom[from] < S.CARD_GAP_SENDER) or #cardHour >= S.CARD_HOUR then
    S.guard.cardsToChat = S.guard.cardsToChat + 1
    return false
  end
  cardFrom[from] = t
  cardHour[#cardHour + 1] = t
  S.card(title, sub, rows, from, onClick, hint, urgent)
  return true
end
S.cardIn = cardIn

-- Your own sends: seconds until you may send kind to name again (0 = now), and why not.
local sentLog = {}
function S.wait(kind, name)
  local list = sentLog[kind .. ":" .. tostring(firstName(name) or name)]
  if not list or #list == 0 then return 0 end
  local t = GetTime()
  local gap = S.COOLDOWN[kind] or 0
  local left = gap - (t - list[#list])
  local cap = S.HOURLY[kind]
  local n, oldest = 0, nil
  for _, at in ipairs(list) do if t - at < 3600 then n = n + 1; oldest = oldest or at end end
  if cap and n >= cap then left = math.max(left, 3600 - (t - oldest)) end
  return math.max(0, math.ceil(left))
end
local function noteSent(kind, name)
  local key = kind .. ":" .. tostring(firstName(name) or name)
  local list = sentLog[key] or {}
  sentLog[key] = list
  list[#list + 1] = GetTime()
  while #list > 12 do table.remove(list, 1) end
end
S.noteSent = noteSent
-- "in 4 min" / "in 40 s"
function S.waitText(secs)
  secs = tonumber(secs) or 0
  if secs >= 90 then return "in " .. math.ceil(secs / 60) .. " min" end
  return "in " .. math.max(1, secs) .. " s"
end
local WAIT_WORDS = { sign = "ask %who% to sign again", toast = "raise another toast to %who%", thank = "thank %who% again",
  memory = "send %who% another memory", band = "toast the fellowship again", name = "share another name" }
local function tooSoon(kind, name)
  local w = S.wait(kind, name)
  if w <= 0 then return false end
  ns.sayAs("journey", "You can " .. (WAIT_WORDS[kind] or "do that again"):gsub("%%who%%", Co_name(name)) .. " " .. S.waitText(w) .. ".")
  return true
end
S.tooSoon = tooSoon

local function sharing() return not ns.db().noJourneyShare end
function S.sharing() return sharing() end

local function send(msg, to)
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
  msg = msg:sub(1, 250)
  local channel = "PARTY"
  if to and not Co_party()[to] then channel = "WHISPER" end
  if channel == "PARTY" and try(IsInGroup) ~= true then return false end
  local ok = pcall(C_ChatInfo.SendAddonMessage, S.PREFIX, msg, channel, channel == "WHISPER" and to or nil)
  return ok
end
S.send = send

-- Can a message reach them now (in your party, or your target)?
function S.reachable(name)
  if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) or not sharing() then return false end
  if Co_party()[name] then return true end
  local info = unitInfo("target")
  return info ~= nil and info.name == name and info.friend
end

function S.sayHi()
  if not sharing() then return end
  local list = S.party()
  if #list == 0 then return end
  local j = journal()
  local ep = J.voice and J.voice.epithet and J.voice.epithet(j) or ""
  local pairs_ = {}
  for _, p in ipairs(list) do
    hiTo[p.name] = true
    local rank = S.bond(p.name)
    local met = S.firstMet(p.name)
    pairs_[#pairs_ + 1] = p.name .. "=" .. rank .. ":" .. (met and J.draw and J.draw.dayOf(j, met) or 0)
  end
  local days = J.draw and J.draw.dayOf(j, now()) or 1
  send(table.concat({ "HI", "1", plain(ep or ""):gsub(";", ""), days, #j.events, J.level() or 0, table.concat(pairs_, ",") }, ";"))
end

-- Every request waits for the other Codex to say it arrived (QA / GA / TA): without that answer in
-- S.ACK_WAIT seconds you hear why it may not have landed.
local acks = {}
S.acks = acks
-- Keyed "QA:<first name>": the answer's sender may carry a surname the name you asked didn't.
local function ackKey(key)
  local kind, name = key:match("^(%u+):(.*)$")
  return kind and (kind .. ":" .. (firstName(name) or name)) or key
end
local function expectAck(key, name, onMissing)
  key = ackKey(key)
  acks[key] = GetTime()
  ns.after(S.ACK_WAIT, function()
    if acks[key] then
      acks[key] = nil
      onMissing()
      if ns.ui and ns.ui.refresh then pcall(ns.ui.refresh) end
    end
  end)
end
local function gotAck(key)
  key = ackKey(key)
  if not acks[key] then return false end
  acks[key] = nil
  return true
end

-- Where a request stands, for their page: "waiting", "seen" (their Codex has it), nil.
function S.signState(name)
  local a = asked[name]
  if not a or GetTime() - a.at > S.SIGN_WINDOW then return nil end
  return a.seen and "seen" or "waiting", a
end
function S.pendingRequest(name)
  local r = requests[name]
  return r and GetTime() - r < S.SIGN_WINDOW
end

function S.askSign(name)
  if not S.reachable(name) then ns.sayAs("journey", "Group up with " .. Co_name(name) .. " or target them to ask."); return false end
  local a = asked[name]
  if a and not a.seen and GetTime() - a.at < S.ACK_WAIT then return false end
  if tooSoon("sign", name) then return false end
  if not send("SQ;" .. name, name) then ns.sayAs("journey", "Couldn't reach " .. Co_name(name) .. " right now."); return false end
  noteSent("sign", name)
  asked[name] = { at = GetTime() }
  ns.sayAs("journey", "Asked " .. Co_name(name) .. " to sign your journal...")
  expectAck("QA:" .. name, name, function()
    if asked[name] and not asked[name].seen then
      ns.sayAs("journey", Co_name(name) .. "'s journal didn't answer: they need the Journey Codex with journal sharing on, and to be in your party or targeted.")
    end
  end)
  return true
end

function S.toast(name)
  if not S.reachable(name) then ns.sayAs("journey", "Group up with " .. Co_name(name) .. " or target them to raise a toast."); return false end
  if tooSoon("toast", name) then return false end
  if not send("TS;" .. name, name) then ns.sayAs("journey", "Couldn't reach " .. Co_name(name) .. " right now."); return false end
  noteSent("toast", name)
  toasted[name] = GetTime()
  local who = plain(name)
  person(name, "toastsGiven")
  J.add("toast", fill({ "Raised a toast to %who% in %zone%", "Lifted a mug to %who% in %zone%", "Drank to %who%'s health in %zone%" },
    who .. now(), { who = who, zone = zone() }), "A toast given", { who = name })
  ns.sayAs("journey", "You raised a toast to " .. Co_name(name) .. "...")
  expectAck("TA:" .. name, name, function()
    ns.sayAs("journey", "No answer from " .. Co_name(name) .. "'s journal: the toast is in yours, but theirs may not have it (they need the Journey Codex).")
  end)
  return true
end

-- A line for the one who asks you to sign, from what you shared with them.
function S.suggestLine(name)
  local j = journal()
  local f = type(j.fellows[name]) == "table" and j.fellows[name] or {}
  local p = type(j.people[name]) == "table" and j.people[name] or {}
  if n0(f.bosses) > 0 then return n0(f.bosses) .. " bosses down together. Proud to have stood beside you." end
  if n0(p.rez) > 0 then return "I picked you up off the floor once. I'd do it again." end
  if n0(f.quests) > 0 then return n0(f.quests) .. " quests side by side. See you on the road!" end
  if n0(f.deaths) > 0 then return "We fell together and got back up. Good luck out there." end
  return "Good luck on the road, friend. Save me a seat by the fire."
end

function S.openSign(name)
  name = name or S.lastRequest
  if not name or not requests[name] then ns.sayAs("journey", "Nobody has asked you to sign their journal lately."); return end
  if GetTime() - requests[name] > S.SIGN_WINDOW then
    requests[name] = nil
    ns.sayAs("journey", Co_name(name) .. " asked a while ago: ask them to send the request again.")
    return
  end
  ns.showMacroCopy({ copyTitle = "Sign " .. Co_name(name) .. "'s journal", body = S.suggestLine(name), paste = true, acceptLabel = "Sign it",
    help = Co_name(name) .. " asked you to write in their journal. Change the line below if you like (up to " .. S.SIGN_MAX
      .. " characters), then click Sign it.",
    onAccept = function(text)
      text = plain(text):gsub("[%c]", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
      if text == "" then return false, "Write a line first." end
      if #text > S.SIGN_MAX then return false, "A signature holds up to " .. S.SIGN_MAX .. " characters (this one has " .. #text .. ")." end
      if not send("SG;" .. name .. ";" .. text, name) then return false, "Couldn't reach " .. Co_name(name) .. " right now." end
      requests[name] = nil
      local j = journal()
      person(name, "signedFor")
      local list = j.wrote[name]
      if type(list) ~= "table" then list = {}; j.wrote[name] = list end
      table.insert(list, 1, { t = now(), s = text, z = zone() })
      while #list > 5 do table.remove(list) end
      local who = plain(name)
      J.add("signed", "Signed " .. who .. "'s journal in " .. zone() .. ": \"" .. text .. "\"", "Signature given", { who = name })
      ns.sayAs("journey", "You signed " .. Co_name(name) .. "'s journal...")
      expectAck("GA:" .. name, name, function()
        ns.sayAs("journey", "No answer from " .. Co_name(name) .. "'s journal yet: your line may not have reached them.")
      end)
      S.checkBond(name)
      if ns.ui and ns.ui.refresh then pcall(ns.ui.refresh) end
      return true
    end })
end

----------------------------------------------------------------------------
-- Thanks: for a rez, a heal that tried, a carry, or simply the company
----------------------------------------------------------------------------
local thanked, gotThanks = {}, {}
-- Why you'd thank them, from what the book saw lately.
function S.thanksReason(name)
  local p = journal().people[name]
  local t = now()
  local events = J.data().events
  for i = #events, math.max(1, #events - 60), -1 do
    local e = events[i]
    if type(e) == "table" and t - n0(e.t) < 3600 then
      if e.k == "rez" and e.who == name then return "rez", "for the resurrection" end
      if e.k == "death" and type(e.tried) == "string" and e.tried:find(name, 1, true) then return "save", "for trying to save you" end
      if (e.k == "boss" or e.k == "run" or e.k == "dungeon") and type(e.with) == "string" and e.with:find(name, 1, true) then
        return "carry", "for the run"
      end
    end
  end
  if type(p) == "table" and t - n0(p.lastTrade) < 1800 then return "trade", "for the trade" end
  if Co_party()[name] then return "company", "for the company" end
  return "help", "for the help"
end
local THANK_WORDS = { rez = "the resurrection", save = "trying to save you", carry = "the run", trade = "the trade",
  company = "the company", help = "the help" }

function S.thank(name)
  if not S.reachable(name) then ns.sayAs("journey", "Group up with " .. Co_name(name) .. " or target them to thank them."); return false end
  if tooSoon("thank", name) then return false end
  local why = S.thanksReason(name)
  if not send("TY;" .. name .. ";" .. why, name) then ns.sayAs("journey", "Couldn't reach " .. Co_name(name) .. " right now."); return false end
  noteSent("thank", name)
  thanked[name] = GetTime()
  person(name, "thanksGiven")
  local who = plain(name)
  J.add("thanks", fill({ "Thanked %who% for %what% in %zone%", "Told %who% how much %what% meant, in %zone%",
    "Found %who% in %zone% to say thank you for %what%" }, who .. now(), { who = who, what = THANK_WORDS[why], zone = zone() }),
    "Thanks given", { who = name })
  ns.sayAs("journey", "You thanked " .. Co_name(name) .. " for " .. THANK_WORDS[why] .. "...")
  expectAck("YA:" .. name, name, function()
    ns.sayAs("journey", "No answer from " .. Co_name(name) .. "'s journal: your thanks are in yours, but theirs may not have them.")
  end)
  S.checkBond(name)
  return true
end

----------------------------------------------------------------------------
-- Memories: a moment you shared, sent into their journal
----------------------------------------------------------------------------
S.MEMORY_MAX = 140
local MEMORY_WEIGHT = { boss = 10, run = 9, dungeon = 8, rare = 7, elite = 7, close = 6, wipe = 6, level = 5, bond = 5,
  fellowship = 5, rez = 5, death = 4, chain = 4, camp = 3, bg = 3, quest = 1 }
local function memoryKey(e) return tostring(e.k) .. ":" .. tostring(e.t) end
-- The moments you shared with them, best first, the ones you already sent left out.
function S.memories(name)
  local sent = journal().memories[name]
  sent = type(sent) == "table" and type(sent.sent) == "table" and sent.sent or {}
  local list = J.companions and J.companions.moments(name, 200) or {}
  local out = {}
  for _, e in ipairs(list) do
    if MEMORY_WEIGHT[e.k] and type(e.s) == "string" and e.s ~= "" and not sent[memoryKey(e)] then out[#out + 1] = e end
  end
  table.sort(out, function(a, b)
    local wa, wb = MEMORY_WEIGHT[a.k] or 0, MEMORY_WEIGHT[b.k] or 0
    if wa ~= wb then return wa > wb end
    return n0(a.t) > n0(b.t)
  end)
  return out
end
local function memoryRec(name)
  local j = journal()
  local r = j.memories[name]
  if type(r) ~= "table" then r = {}; j.memories[name] = r end
  if type(r.sent) ~= "table" then r.sent = {} end
  if type(r.got) ~= "table" then r.got = {} end
  return r
end
function S.receivedMemories(name)
  local r = journal().memories[name]
  return type(r) == "table" and type(r.got) == "table" and r.got or {}
end

function S.shareMemory(name, e)
  if not S.reachable(name) then ns.sayAs("journey", "Group up with " .. Co_name(name) .. " or target them to share a memory."); return false end
  if tooSoon("memory", name) then return false end
  e = e or S.memories(name)[1]
  if not e then ns.sayAs("journey", "No shared moment left to send " .. Co_name(name) .. ": go make some more."); return false end
  local text = plain(e.s):gsub("[%c;]", " "):sub(1, S.MEMORY_MAX)
  local days = math.max(0, math.floor((now() - n0(e.t)) / 86400))
  if not send("MM;" .. name .. ";" .. tostring(e.k) .. ";" .. n0(e.l) .. ";" .. days .. ";" .. text, name) then
    ns.sayAs("journey", "Couldn't reach " .. Co_name(name) .. " right now.")
    return false
  end
  noteSent("memory", name)
  memoryRec(name).sent[memoryKey(e)] = now()
  person(name, "memGiven")
  ns.sayAs("journey", "You sent " .. Co_name(name) .. " a memory: \"" .. text .. "\"")
  expectAck("MA:" .. name, name, function()
    ns.sayAs("journey", "No answer from " .. Co_name(name) .. "'s journal: the memory may not have reached them.")
  end)
  return true
end

----------------------------------------------------------------------------
-- The band: a toast to the whole fellowship, and its name shared
----------------------------------------------------------------------------
local bandToasted = {}
function S.toastBand(key)
  local g = journal().fellowships[key]
  if type(g) ~= "table" then return false end
  local here = S.bandHere(key)
  if #here == 0 then ns.sayAs("journey", "Group up with your fellowship to raise a toast to it."); return false end
  if tooSoon("band", key) then return false end
  local fname = S.fellowshipName(g, key)
  if not send("TB;" .. key .. ";" .. fname) then ns.sayAs("journey", "Couldn't reach your party right now."); return false end
  noteSent("band", key)
  bandToasted[key] = GetTime()
  g.toasts = n0(g.toasts) + 1
  local e = J.add("toast", fill({ "Raised a toast to %name% in %zone%: %who% drank with you", "Lifted a mug to %name%, with %who%, in %zone%" },
    key .. now(), { name = fname, who = S.listText(here), zone = zone() }), "A toast to the fellowship", nil)
  if type(e) == "table" then e.with = key end
  ns.sayAs("journey", "You raised a toast to " .. fname .. "...")
  return true
end

local namePending = {}
function S.shareName(key, text)
  if not sharing() or #S.bandHere(key) == 0 then return end
  -- one name a minute: a quick run of renames sends only the last one, when the minute is up
  local w = S.wait("name", key)
  if w > 0 then
    local first = not namePending[key]
    namePending[key] = text
    if first then
      ns.after(w + 0.1, function()
        local latest = namePending[key]
        namePending[key] = nil
        if latest then S.shareName(key, latest) end
      end)
    end
    return
  end
  if send("FN;" .. key .. ";" .. text) then noteSent("name", key) end
end
-- Take the name a fellow gave the band.
function S.useOfferedName(key)
  local g = journal().fellowships[key]
  if type(g) ~= "table" or not g.offered then return false end
  g.named, g.offered, g.offeredBy = g.offered, nil, nil
  ns.sayAs("journey", "Your fellowship is now " .. g.named .. ".")
  return true
end

local HANDLE = {}
function HANDLE.HI(from, f)
  local p = person(from)
  if not p then return end
  local mine = me()
  local bond, metDay
  for pair in tostring(f[7] or ""):gmatch("[^,]+") do
    local n, r, d = pair:match("^(.-)=(%d+):(%d+)$")
    if isMe(n) then bond, metDay = tonumber(r), tonumber(d) end
  end
  p.codex = { ep = plain(f[3] or ""), day = tonumber(f[4]), moments = tonumber(f[5]), level = tonumber(f[6]), bond = bond, met = metDay, at = now() }
  if not hiTo[from] and Co_party()[from] then S.sayHi() end
end
function HANDLE.SQ(from, f)
  if not isMe(f[2]) then return end
  send("QA;" .. from, from)
  local again = requests[from] and GetTime() - requests[from] < 300
  requests[from] = GetTime()
  S.lastRequest = from
  if again then return end
  ns.sayAs("journey", Co_name(from) .. " asks you to sign their journal: click the card, or type /codex sign.")
  cardIn(from, Co_name(from):upper() .. " ASKS FOR A LINE", "Sign their journal: they'll keep what you write", {
    { J.ICON.signed, "Suggested", S.suggestLine(from) },
    { J.ICON.pal, "Or later", "/codex sign" },
  }, function() S.openSign(from) end, "Click to write your line  -  right-click to dismiss", true)
  if ns.ui and ns.ui.refresh then pcall(ns.ui.refresh) end
end
-- The other Codex has the request / your line / your toast.
function HANDLE.QA(from, f)
  if not isMe(f[2]) or not gotAck("QA:" .. from) then return end
  if asked[from] then asked[from].seen = true end
  ns.sayAs("journey", Co_name(from) .. " got your request: their line lands here once they write it.")
  if ns.ui and ns.ui.refresh then pcall(ns.ui.refresh) end
end
function HANDLE.GA(from, f)
  if not isMe(f[2]) or not gotAck("GA:" .. from) then return end
  ns.sayAs("journey", Co_name(from) .. " has your line in their journal.")
  cardIn(from, "YOUR LINE ARRIVED", Co_name(from) .. " keeps it in their journal", { { J.ICON.signed, "Signed", "Day " .. (J.draw and J.draw.dayOf(journal(), now()) or 1) } })
end
function HANDLE.TA(from, f)
  if not isMe(f[2]) or not gotAck("TA:" .. from) then return end
  ns.sayAs("journey", Co_name(from) .. " got your toast.")
  cardIn(from, "TOAST RECEIVED", Co_name(from) .. " drank to that", { { J.ICON.toast, "Where", zone() } })
end
function HANDLE.SG(from, f, raw)
  if not isMe(f[2]) then return end
  if not asked[from] or GetTime() - asked[from].at > S.SIGN_WINDOW then return end
  asked[from] = nil
  send("GA;" .. from, from)
  local text = plain(raw:match("^SG;[^;]*;(.*)$") or ""):sub(1, S.SIGN_MAX)
  if text == "" then return end
  local j = journal()
  person(from)
  local list = j.signatures[from]
  if type(list) ~= "table" then list = {}; j.signatures[from] = list end
  table.insert(list, 1, { t = now(), s = text, z = zone() })
  while #list > 5 do table.remove(list) end
  local who = plain(from)
  J.add("signed", who .. " signed your journal in " .. zone() .. ": \"" .. text .. "\"", "Signature", { who = from })
  cardIn(from, "YOUR JOURNAL IS SIGNED", Co_name(from) .. " wrote a line", { { J.ICON.signed, "", text } })
  S.checkBond(from)
end
function HANDLE.TS(from, f)
  if not isMe(f[2]) then return end
  send("TA;" .. from, from)
  if gotToast[from] and GetTime() - gotToast[from] < 3600 then return end
  gotToast[from] = GetTime()
  if not person(from, "toasts") then return end
  local who = plain(from)
  J.add("toast", fill({ "%who% raised a toast to you in %zone%", "In %zone%, %who% lifted a mug in your name",
    "%who% drank to your health in %zone%" }, who .. now(), { who = who, zone = zone() }), "A toast", { who = from })
  local back = toasted[from] and GetTime() - toasted[from] < 600
  cardIn(from, "A TOAST", Co_name(from) .. " raised a toast to you", { { J.ICON.toast, "Where", zone() } },
    not back and function() if not S.toast(from) then
      if J.companions then J.companions.select(from) end
      if J.openPage then J.openPage("Companions") end
      ns.openTab("journey")
    end end or nil,
    not back and "Click to toast them back  -  right-click to dismiss" or nil)
end
function HANDLE.LV(from, f)
  local lvl = tonumber(f[2])
  local p = Co_party()[from]
  if not lvl or not p or lvl < 2 or lvl > 60 or lvl ~= math.floor(lvl) then return end
  -- their party frame must agree (a level or so behind while the game catches up), and only rising
  if p.level and (lvl < p.level or lvl > p.level + 1) then return end
  if (cheered[from] or 0) >= lvl then return end
  cheered[from] = lvl
  if J.party and J.party.cheered and J.party.cheered(from, lvl) then return end
  local key = from .. ":" .. lvl
  local who = plain(from)
  J.add("cheer", fill({ "%who% reached level %n% at your side in %zone%", "Cheered as %who% hit level %n% in %zone%" }, key,
    { who = who, n = lvl, zone = zone() }), "Level " .. lvl, { who = from })
end

function HANDLE.TY(from, f)
  if not isMe(f[2]) then return end
  send("YA;" .. from, from)
  if gotThanks[from] and GetTime() - gotThanks[from] < 600 then return end
  gotThanks[from] = GetTime()
  if not person(from, "thanksGot") then return end
  local what = THANK_WORDS[f[3] or ""] or THANK_WORDS.help
  local who = plain(from)
  J.add("thanks", fill({ "%who% thanked you for %what% in %zone%", "In %zone%, %who% came to thank you for %what%",
    "%who% sought you out in %zone% to say thanks for %what%" }, who .. now(), { who = who, what = what, zone = zone() }),
    "Thanks", { who = from })
  cardIn(from, "THANK YOU", Co_name(from) .. " thanked you for " .. what, { { J.ICON.thanks, "Where", zone() } })
  if ns.refreshTab then ns.refreshTab("journey") end
  S.checkBond(from)
end
function HANDLE.YA(from, f)
  if not isMe(f[2]) or not gotAck("YA:" .. from) then return end
  ns.sayAs("journey", Co_name(from) .. " got your thanks.")
end
function HANDLE.MM(from, f, raw)
  if not isMe(f[2]) then return end
  send("MA;" .. from, from)
  local text = plain(raw:match("^MM;[^;]*;[^;]*;[^;]*;[^;]*;(.*)$") or ""):sub(1, S.MEMORY_MAX)
  if text == "" or not person(from, "memGot") then return end
  local r = memoryRec(from)
  for _, m in ipairs(r.got) do if m.s == text then return end end
  local hour = 0
  for _, m in ipairs(r.got) do if now() - n0(m.t) < 3600 then hour = hour + 1 end end
  if hour >= 3 then S.guard.dropped = S.guard.dropped + 1; return end
  local days = tonumber(f[5]) or 0
  table.insert(r.got, 1, { t = now(), s = text, k = f[3], l = tonumber(f[4]), ago = days })
  while #r.got > 8 do table.remove(r.got) end
  local who = plain(from)
  local when = days <= 0 and "today" or days == 1 and "yesterday" or (days .. " days ago")
  J.add("memory", fill({ "%who% sent you a memory from their journal: \"%text%\"", "%who% remembered a day with you (%when%): \"%text%\"",
    "From %who%'s journal, a page about you: \"%text%\"" }, who .. text, { who = who, text = text, when = when }),
    "A memory", { who = from })
  cardIn(from, "A MEMORY FROM " .. Co_name(from):upper(), "From their journal, " .. when, { { J.ICON.memory, "", text } })
  if ns.refreshTab then ns.refreshTab("journey") end
end
function HANDLE.MA(from, f)
  if not isMe(f[2]) or not gotAck("MA:" .. from) then return end
  ns.sayAs("journey", Co_name(from) .. " keeps the memory in their journal now.")
end
function HANDLE.TB(from, f)
  if not Co_party()[from] then return end
  local key = S.keyFrom(f[2] or "", from)
  local fname = plain(f[3] or ""):sub(1, 32)
  send("BA;" .. from, from)
  if gotToast["band:" .. from] and GetTime() - gotToast["band:" .. from] < 600 then return end
  gotToast["band:" .. from] = GetTime()
  person(from, "toasts")
  local g = key and journal().fellowships[key]
  local mine = type(g) == "table" and S.fellowshipName(g, key) or fname
  if type(g) == "table" then g.toasts = n0(g.toasts) + 1 end
  local who = plain(from)
  local e = J.add("toast", fill({ "%who% raised a toast to %name%, and you drank with them in %zone%",
    "In %zone%, %who% lifted a mug to the fellowship: %name%" }, who .. now(), { who = who, name = mine, zone = zone() }),
    "A toast to the fellowship", { who = from })
  if type(e) == "table" and type(g) == "table" then e.with = key end
  cardIn(from, "TO THE FELLOWSHIP!", Co_name(from) .. " raised a toast to " .. mine, { { J.ICON.toast, "Where", zone() } })
  if ns.refreshTab then ns.refreshTab("journey") end
end
function HANDLE.BA(from, f)
  if not isMe(f[2]) then return end
  ns.sayAs("journey", Co_name(from) .. " drank to the fellowship with you.")
end
function HANDLE.FN(from, f)
  if not Co_party()[from] then return end
  local key = S.keyFrom(f[2] or "", from)
  local g = key and journal().fellowships[key]
  local text = plain(f[3] or ""):gsub("^%s+", ""):gsub("%s+$", "")
  if type(g) ~= "table" or #text < 3 or #text > 32 or g.named == text or g.offered == text then return end
  g.offered, g.offeredBy = text, from
  if ns.refreshTab then ns.refreshTab("journey") end
  cardIn(from, "A NAME FOR YOUR FELLOWSHIP", Co_name(from) .. " calls it " .. text, { { J.ICON.fellowship, "Click", "to use the name" } },
    function()
      S.useOfferedName(key)
      if S.openFellowship then S.openFellowship(key) end
    end, "Click to use this name  -  right-click to dismiss")
end

-- A sender as the name you know them by: Forever gives "Ever Highwind" as the sender of a player
-- your party frame calls "Ever" (or the reverse). Every table here (party, requests, toasts, the
-- reply's whisper target) uses the party's or your target's form, so the sender takes it.
function S.knownName(name)
  local f = firstName(name)
  if not f then return name end
  for _, p in ipairs(S.party()) do
    if firstName(p.name) == f then return p.name end
  end
  local info = unitInfo("target")
  if info and info.name and firstName(info.name) == f then return info.name end
  return name
end

local function addonMessage(prefix, text, channel, sender)
  if prefix ~= S.PREFIX or type(text) ~= "string" or not sharing() then return end
  local from = S.knownName(short(sender))
  if not from or isMe(from) or J.isForgotten(from) then return end
  if channel ~= "PARTY" and channel ~= "WHISPER" and channel ~= "RAID" then return end
  local kind = text:match("^(%u%u);") or text:match("^(%u%u)$")
  local h = kind and HANDLE[kind]
  if not h or not admit(from, kind, channel) then return end
  local f = {}
  for part in (text:sub(1, 255) .. ";"):gmatch("([^;]*);") do f[#f + 1] = part end
  h(from, f, text)
end

----------------------------------------------------------------------------
-- The roster and the tick
----------------------------------------------------------------------------
local roster = {}
local function rosterChanged()
  local now_ = {}
  local fresh = false
  for _, p in ipairs(S.party()) do
    now_[p.name] = true
    if not roster[p.name] then
      fresh = true
      hiTo[p.name] = nil
      local j = journal()
      local s = j.sighted[p.name]
      if type(s) ~= "table" then s = { f = now(), n = 0, d = 0 }; j.sighted[p.name] = s end
      remember(s, { class = p.class, race = p.race, level = p.level })
      local last = S.lastContact(p.name)
      if S.inBook(p.name) and last and now() - last >= S.REUNION_GAP then S.reunion(p.name, true, now() - last) end
      s.l = now()
      S.remindNote(p.name, "party")
    end
  end
  roster = now_
  if fresh then
    if S.hiTimer then return end
    S.hiTimer = true
    ns.after(4, function() S.hiTimer = nil; S.sayHi() end)
  end
end

local function tick()
  local list = S.party()
  for _, p in ipairs(list) do S.trace(p.name, 1); S.checkBond(p.name) end
  groupTick(list)
  S.flushCards()
end

local HANDLERS = {
  NAME_PLATE_UNIT_ADDED = function(unit) S.sighted(unitInfo(unit, true)) end,
  PLAYER_TARGET_CHANGED = function()
    local info = unitInfo("target")
    if info then info.how = "target" end
    S.sighted(info)
  end,
  UPDATE_MOUSEOVER_UNIT = function() S.sighted(unitInfo("mouseover", true)) end,
  GROUP_ROSTER_UPDATE = rosterChanged,
  CHAT_MSG_WHISPER = function(_, sender, _, _, _, flag) S.whisper(sender, true, flag) end,
  CHAT_MSG_WHISPER_INFORM = function(_, target) S.whisper(target, false) end,
  CHAT_MSG_ADDON = addonMessage,
  PLAYER_DEAD = function() ns.after(0.3, function() pcall(died) end) end,
  CHAT_MSG_COMBAT_HONOR_GAIN = honorKill,
  PLAYER_REGEN_ENABLED = function() S.flushCards() end,
  PLAYER_LEVEL_UP = function(lvl) if sharing() and #S.party() > 0 then send("LV;" .. tostring(lvl)) end end,
  UNIT_SPELLCAST_SUCCEEDED = partyCast,
}

local frame
function ns.startJourneySocial()
  if frame then return end
  journal()
  pcall(S.tidy)
  S.seedBonds()
  pcall(S.prune, true)
  if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, S.PREFIX) end
  frame = CreateFrame("Frame")
  for event in pairs(HANDLERS) do
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
      if frame.RegisterUnitEvent then
        pcall(frame.RegisterUnitEvent, frame, event, "party1", "party2")
        S.castFrame = CreateFrame("Frame")
        pcall(S.castFrame.RegisterUnitEvent, S.castFrame, event, "party3", "party4")
        if ns.perfWatch then ns.perfWatch(S.castFrame, "JourneySocial.lua") end
        S.castFrame:SetScript("OnEvent", function(_, _, ...) pcall(partyCast, ...) end)
      end
    else
      pcall(frame.RegisterEvent, frame, event)
    end
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneySocial.lua") end
  frame:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(HANDLERS[event], ...)
    if not ok and not S.errored then S.errored = true; ns.sayAs("journey", "journey social error: " .. plain(err)) end
  end)
  for _, p in ipairs(S.party()) do roster[p.name] = true end
  ns.every(5, function()
    local ok, err = pcall(tick)
    if not ok and not S.errored then S.errored = true; ns.sayAs("journey", "journey social error: " .. plain(err)) end
  end)
  ns.after(20, function() pcall(S.anniversaries) end)
  -- your note and bond on a player's tooltip
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
      and Enum.TooltipDataType.Unit then
    pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Unit, function(tip) pcall(ns.perfRun, "JourneySocial.lua tooltip", unitTip, tip) end)
    S.tooltipHook = "data"
  elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tip) pcall(ns.perfRun, "JourneySocial.lua tooltip", unitTip, tip) end)
    S.tooltipHook = "script"
  end
  -- the key binding's button (CLICK LevelingCodexJourneyAdd:LeftButton)
  local b = CreateFrame("Button", "LevelingCodexJourneyAdd", UIParent)
  b:Hide()
  b:SetScript("OnClick", function() S.addTarget() end)
  -- No entries in the game's unit menus (Menu.ModifyMenu): our buttons sit in the menu the game's
  -- CloseMenus reads when Escape or the pad's B closes a trainer, crafting or vendor window, and
  -- Forever then forbade SetPreferredGamepadInteractTarget ("LevelingCodex_Journey has been
  -- blocked"). Add my target, /codex add and the key binding add someone instead.
  -- Today's entry: one face you miss
  if J.tales and J.tales.todayLines and not S.wrappedToday then
    S.wrappedToday = true
    local today = J.tales.todayLines
    J.tales.todayLines = function(since)
      local out = today(since)
      local ok, m = pcall(S.missed)
      if ok and m[1] then out[#out + 1] = S.missedLine(m[1]) end
      return out
    end
  end
end

function ns.journeySocialDebugLines()
  local j = journal()
  local seen, books, groups = 0, 0, 0
  for name in pairs(j.sighted) do seen = seen + 1; if S.inBook(name) then books = books + 1 end end
  for _, g in pairs(j.fellowships) do if type(g) == "table" and g.formed then groups = groups + 1 end end
  return { "journey social: " .. seen .. " seen (" .. books .. " in the book), " .. groups .. " fellowships, " .. #j.portraits
    .. " portraits, unit menus never touched, sharing " .. (sharing() and "on" or "off") }
end
