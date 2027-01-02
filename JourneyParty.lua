-- JourneyParty.lua: the party's own moments (J.party, Pt; after JourneyDungeons.lua).
--   cheer   a companion reaching a level at your side (every player, not only those with the Codex;
--           JourneySocial's LV message and this file write it once between them: J.party.cheered)
--   raised  you brought a party member back from the dead (your resurrection spell, then they live again)
--   invite  a stranger asked you into their group and you went (once per person)
--   parted  the end of a group of 15 minutes or more: who, how long, where, what you did together
--   party   your first full party of five
--   journey.people[name] gains raised (by you) and invited (the time they first asked you).
-- Events are pcall-registered; ASCII, our own wording, all pcall'd.
local _, ns = ...
local Q = ns.quests
local J = ns.journey
if not J then return end
local function try(...) return Q.try(...) end

local Pt = {}
J.party = Pt

Pt.PART_AFTER = 900    -- a group this long gets a parting line
Pt.REZ_WAIT = 20       -- seconds after your resurrection spell for them to rise
Pt.INVITE_WAIT = 120   -- seconds between an invite and the group it made
Pt.LEVEL_AFTER = 60    -- a companion must be with you this long before their level counts as at your side
-- Your resurrection spells by name (English; another language never matches and nothing is written).
Pt.REZ = { ["Resurrection"] = true, ["Redemption"] = true, ["Ancestral Spirit"] = true, ["Rebirth"] = true }

J.ICON.raised = "Spell_Holy_Resurrection"
J.ICON.invite = "INV_Letter_15"
J.ICON.parted = "Ability_Rogue_Sprint"
J.ICON.party = "Spell_Holy_PrayerOfFortitude"

local function plain(s) return Q.plain(tostring(s or "")) end
local function now() return J.now() end
local function n0(v) return tonumber(v) or 0 end
local function num(v)
  if type(issecretvalue) == "function" and issecretvalue(v) then return nil end
  return tonumber(v)
end
local function zone()
  local _, land = J.here()
  return plain(land or J.zoneName() or "the wilds")
end
local function pick(lines, seed, vars)
  if J.fresh then return J.fresh(lines, seed, vars.kind or "pal", vars) end
  return J.fill(J.pick(lines, seed), vars)
end
local function names(list)
  if #list == 0 then return nil end
  if #list == 1 then return list[1] end
  return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end
local function span(secs)
  if J.voice and J.voice.span then return J.voice.span(secs) end
  return math.floor((tonumber(secs) or 0) / 60) .. " minutes"
end

local function party()
  local out = {}
  if try(IsInRaid) == true then return out end
  local n = num(try(GetNumSubgroupMembers)) or 0
  for i = 1, math.min(4, n) do
    local unit = "party" .. i
    local name = try(UnitName, unit)
    if type(name) == "string" and name ~= "" and name ~= "Unknown" and not (J.isForgotten and J.isForgotten(name)) then
      out[#out + 1] = { name = name, unit = unit, level = num((try(UnitLevel, unit))) }
    end
  end
  return out
end

local function person(name, field)
  if J.social and J.social.person then return J.social.person(name, field) end
end

----------------------------------------------------------------------------
-- The words
----------------------------------------------------------------------------
local CHEER = { "%who% reached level %n% at your side in %zone%", "Cheered as %who% hit level %n% in %zone%",
  "%who% grew to level %n% while you fought together in %zone%", "A golden flash beside you in %zone%: %who% made level %n%",
  "Clapped %who% on the back for level %n%, there in %zone%" }
local RAISED = { "Brought %who% back from the dead in %zone%", "Called %who% back to the living in %zone%",
  "%who% fell in %zone%, and you would not let it stand", "Spared %who% the corpse run in %zone%",
  "A word of power in %zone%, and %who% breathed again",
    "Knelt beside %who% in %zone% and brought them back",
    "Gave %who% their life back in %zone%. They owe you one" }
local INVITE = { "%who% asked you into their group in %zone%, and you said yes", "A stranger, %who%, waved you into their party in %zone%",
  "Took up %who%'s offer of company in %zone%", "%who% invited a stranger along in %zone%: that stranger was you",
    "%who% saw you fighting alone in %zone% and offered a place in the group",
    "A party invite from %who% in %zone%, and a new road shared",
    "Joined %who%'s band in %zone% on a whim" }
local PARTED = { "Parted ways with %who% after %time% together in %zone%%what%", "The road split in %zone%: %who% went on alone after %time%%what%",
  "Said your goodbyes to %who% in %zone% after %time% on the same road%what%", "%time% with %who%, and then the party broke up in %zone%%what%",
    "After %time% side by side, %who% and you went separate ways in %zone%%what%",
    "The party ended in %zone%: %time% with %who%%what%",
    "Waved goodbye to %who% in %zone%, %time% of road behind you%what%" }
local FULL = { "Your first full party of five, in %zone%: %who%", "Five strong for the first time, in %zone%, with %who%",
  "A full party at last, in %zone%: you, %who%",
    "Five of you on one road for the first time, in %zone%: you, %who%",
    "Your first party of five came together in %zone%: %who%" }

----------------------------------------------------------------------------
-- Cheers: a companion's level, written once whoever notices first
----------------------------------------------------------------------------
function Pt.cheered(name, lvl)
  local events = J.data().events
  local key = "Level " .. tostring(lvl)
  for i = #events, math.max(1, #events - 40), -1 do
    local e = events[i]
    if e.k == "cheer" and e.d == key and (e.who == name or e.who == plain(name)) then return true end
  end
  return false
end
function Pt.cheer(name, lvl)
  if Pt.cheered(name, lvl) then return nil end
  return J.add("cheer", pick(CHEER, name .. lvl, { who = plain(name), n = lvl, zone = zone(), kind = "cheer" }), "Level " .. lvl, { who = name })
end

----------------------------------------------------------------------------
-- The group: levels, deaths and rezzes, partings
----------------------------------------------------------------------------
local seen = {} -- name -> { level, since, dead }
local group -- { start, names = { name = true }, order = { names }, zone, events = #events at the start }
local rezAt -- GetTime() of your last resurrection spell
local invite -- { name, at }

-- journey.groupNow = { start, order, seen }: the group survives a /reload (seen within 10 minutes)
local function startGroup(list)
  local j = J.data()
  local keep = type(j.groupNow) == "table" and now() - n0(j.groupNow.seen) < 600 and type(j.groupNow.order) == "table"
  group = { start = keep and n0(j.groupNow.start) or now(), names = {}, order = {}, zone = zone() }
  if keep then
    for _, n in ipairs(j.groupNow.order) do
      if type(n) == "string" and not group.names[n] then group.names[n] = true; group.order[#group.order + 1] = n end
    end
  end
  for _, p in ipairs(list) do
    if not group.names[p.name] then group.names[p.name] = true; group.order[#group.order + 1] = p.name end
  end
  j.groupNow = { start = group.start, order = group.order, seen = now() }
end

local function together(since)
  local q, b, d = 0, 0, 0
  for _, e in ipairs(J.data().events) do
    if n0(e.t) >= since and type(e.with) == "string" then
      if e.k == "quest" or e.k == "chain" or e.k == "elite" then q = q + 1
      elseif e.k == "boss" then b = b + 1
      elseif e.k == "dungeon" or e.k == "run" then d = d + 1 end
    end
  end
  return q, b, d
end

local function endGroup()
  local g = group
  group = nil
  J.data().groupNow = nil
  if not g then return end
  local secs = now() - g.start
  if secs < Pt.PART_AFTER or #g.order == 0 then return end
  local q, b = together(g.start)
  local bits = {}
  if q > 0 then bits[#bits + 1] = q == 1 and "one quest" or (q .. " quests") end
  if b > 0 then bits[#bits + 1] = b == 1 and "one boss" or (b .. " bosses") end
  local what = #bits > 0 and (": " .. names(bits) .. " side by side") or ""
  local shown = {}
  for i, n in ipairs(g.order) do if i <= 3 then shown[#shown + 1] = plain(n) end end
  if #g.order > 3 then shown[#shown + 1] = (#g.order - 3) .. " more" end
  local e = J.add("parted", pick(PARTED, table.concat(g.order, ",") .. g.start, { who = names(shown), time = span(secs), zone = zone(),
    what = what, kind = "parted" }), "Together " .. span(secs), { who = g.order[1] })
  if type(e) == "table" then e.with = table.concat(g.order, ",") end
end
Pt.endGroup = endGroup

local function roster()
  local list = party()
  if #list == 0 then
    endGroup()
    return
  end
  if not group then startGroup(list) end
  for _, p in ipairs(list) do
    if not group.names[p.name] then group.names[p.name] = true; group.order[#group.order + 1] = p.name end
    if not seen[p.name] then seen[p.name] = { level = p.level, since = GetTime() } end
  end
  -- an invite you took from someone outside your book
  if invite and GetTime() - invite.at <= Pt.INVITE_WAIT then
    for _, p in ipairs(list) do
      if p.name == invite.name or (J.social and J.social.firstName and J.social.firstName(p.name) == J.social.firstName(invite.name)) then
        local who = p.name
        invite = nil
        local rec = J.data().people
        local pr = type(rec) == "table" and rec[who]
        if not (type(pr) == "table" and pr.invited) then
          local mark = person(who)
          if type(mark) == "table" then mark.invited = now() end
          J.add("invite", pick(INVITE, who, { who = plain(who), zone = zone(), kind = "invite" }), "Invited", { who = who })
        end
        break
      end
    end
  end
  -- the first full party of five
  local j = J.data()
  if #list >= 4 and not j.fullParty then
    j.fullParty = now()
    local shown = {}
    for _, p in ipairs(list) do shown[#shown + 1] = plain(p.name) end
    local e = J.add("party", pick(FULL, "full", { who = names(shown), zone = zone(), kind = "party" }), "Five strong", nil)
    if type(e) == "table" then
      local w = {}
      for _, p in ipairs(list) do w[#w + 1] = p.name end
      e.with = table.concat(w, ",")
    end
  end
end

local function tick()
  local list = party()
  if #list == 0 then return end
  if group and type(J.data().groupNow) == "table" then J.data().groupNow.seen = now() end
  for _, p in ipairs(list) do
    local s = seen[p.name]
    if not s then s = { level = p.level, since = GetTime() }; seen[p.name] = s end
    -- a level gained at your side
    if p.level and s.level and p.level == s.level + 1 and GetTime() - s.since >= Pt.LEVEL_AFTER then Pt.cheer(p.name, p.level) end
    if p.level then s.level = p.level end
    -- back from the dead after your resurrection spell
    local isDead = try(UnitIsDeadOrGhost, p.unit) == true
    if s.dead and not isDead and rezAt and GetTime() - rezAt <= Pt.REZ_WAIT then
      rezAt = nil
      local pr = person(p.name, "raised")
      J.add("raised", pick(RAISED, p.name .. now(), { who = plain(p.name), zone = zone(), kind = "raised" }), "Raised by you", { who = p.name })
      if J.social and J.social.checkBond and pr then pcall(J.social.checkBond, p.name) end
    end
    s.dead = isDead
  end
end

local function spellName(spellID)
  if type(issecretvalue) == "function" and issecretvalue(spellID) then return nil end
  local id = tonumber(spellID)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellName then
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and type(n) == "string" then return ns.enSpell(n, id) end
  end
  local n = try(GetSpellInfo, id)
  return type(n) == "string" and ns.enSpell(n, id) or nil
end
local function cast(unit, _, spellID)
  if unit ~= "player" then return end
  local name = spellName(spellID)
  if name and Pt.REZ[name] then rezAt = GetTime() end
end

local HANDLERS = {
  GROUP_ROSTER_UPDATE = roster,
  PARTY_INVITE_REQUEST = function(name)
    if type(name) ~= "string" or name == "" then return end
    if type(issecretvalue) == "function" and issecretvalue(name) then return end
    name = name:match("^([^%-]+)") or name
    if J.social and J.social.inBook and J.social.inBook(name) then return end
    invite = { name = name, at = GetTime() }
  end,
  UNIT_SPELLCAST_SUCCEEDED = cast,
}

local frame
function ns.startJourneyParty()
  if frame then return end
  frame = CreateFrame("Frame")
  for event in pairs(HANDLERS) do
    if event == "UNIT_SPELLCAST_SUCCEEDED" and frame.RegisterUnitEvent then
      pcall(frame.RegisterUnitEvent, frame, event, "player")
    else
      pcall(frame.RegisterEvent, frame, event)
    end
  end
  if ns.perfWatch then ns.perfWatch(frame, "JourneyParty.lua") end
  frame:SetScript("OnEvent", function(_, event, ...)
    local ok, err = pcall(HANDLERS[event], ...)
    if not ok and not Pt.errored then Pt.errored = true; ns.sayAs("journey", "journey party error: " .. plain(err)) end
  end)
  local list = party()
  if #list > 0 then
    startGroup(list)
    for _, p in ipairs(list) do seen[p.name] = { level = p.level, since = GetTime() } end
  end
  ns.every(1, function()
    local ok, err = pcall(tick)
    if not ok and not Pt.errored then Pt.errored = true; ns.sayAs("journey", "journey party error: " .. plain(err)) end
  end)
end

function ns.journeyPartyDebugLines()
  return { "journey party: " .. (group and ("a group of " .. #group.order .. " for " .. math.floor((now() - group.start) / 60) .. " min")
    or "no group") .. (invite and (", an invite from " .. plain(invite.name)) or "") }
end
