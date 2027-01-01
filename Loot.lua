local _, ns = ...
local L = { version=0 }
ns.loot = L
L.labels = {upgrade="Upgrade",sidegrade="Sidegrade",downgrade="Downgrade",cannotEquip="Cannot equip",needsReview="Needs review",loading="Loading"}
L.slotNames = {[1]="Head",[2]="Neck",[3]="Shoulders",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",
  [9]="Wrists",[10]="Hands",[11]="Ring 1",[12]="Ring 2",[13]="Trinket 1",[14]="Trinket 2",
  [15]="Back",[16]="Main hand",[17]="Off hand",[18]="Ranged / relic"}
L.slotOrder = {1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
function L.call(fn, ...)
  if type(fn) ~= "function" then return end
  local ok,a,b,c,d,e,f,g,h,i,j,k,l,m = pcall(fn,...)
  if ok then return a,b,c,d,e,f,g,h,i,j,k,l,m end
end
local listeners = {}
function L.subscribe(fn)
  listeners[fn]=true
  return function() listeners[fn]=nil end
end
local pending
-- Refreshes that change what you carry or wear, not what an item is: a loaded item read before
-- one of these is kept (L.dataVersion stays), any other refresh reads items again.
L.dataVersion=0
-- So does the folded refresh for items nobody here asked about ("item data"): the items still
-- loading are never stable and are read again anyway; re-reading every loaded item's stats and
-- tooltip because some other item loaded was a 7-14 ms frame every 5 s while browsing the auction
-- house (2026-12-10, the hitch report).
-- Skill, spell and talent changes and an item we asked for loading don't change what other items
-- are either (2026-12-10: a weapon skill-up or a waited item read and compared every bag item again,
-- the 15-17 ms Loot.lua:35 frames): your proficiencies and build are compared afresh, the items kept.
local KEEPS_ITEMS={BAG_UPDATE_DELAYED=true,PLAYER_REGEN_ENABLED=true,PLAYER_EQUIPMENT_CHANGED=true,["item data"]=true,
  SKILL_LINES_CHANGED=true,SPELLS_CHANGED=true,TRAIT_CONFIG_UPDATED=true,CHARACTER_POINTS_CHANGED=true,
  GET_ITEM_INFO_RECEIVED=true,ITEM_DATA_LOAD_RESULT=true,UPDATE_FACTION=true}
function L.refresh(reason)
  L.version=L.version+1
  if not KEEPS_ITEMS[reason] then L.dataVersion=L.dataVersion+1 end
  L.dirty=true
  L.lastReason=reason
  if pending then return end
  pending=true
  ns.after(0.1,function()
    pending=false
    local clock=type(debugprofilestop)=="function" and debugprofilestop
    local t0=clock and clock()
    for fn in pairs(listeners) do L.call(fn,reason) end
    L.flushes=(L.flushes or 0)+1
    if t0 then
      local ms=clock()-t0
      L.lastFlushMs=ms
      if ms>(L.worstFlushMs or 0) then L.worstFlushMs=ms end
    end
  end)
end
-- Item data arrives for every item any code asks about: an auction house scan loads
-- thousands, and refreshing the gear and bag comparisons for each one hitched the game.
-- Only an item the loot code is waiting for refreshes at once; any other one is folded
-- into one refresh 5 s later, and none while an auction scan runs.
L.waiting={}
local stray
local function flushStray()
  local A=ns.auction
  if A and ((A.scanning and A.scanning()) or (A.sniper and A.sniper.on)) then ns.after(5,flushStray) return end
  stray=false
  L.refresh("item data")
end
function L.itemData(event,id)
  L.itemEvents=(L.itemEvents or 0)+1
  id=tonumber(id)
  if id and L.waiting[id] then L.waiting[id]=nil; L.refresh(event) return end
  L.strayEvents=(L.strayEvents or 0)+1
  if stray or not ns.after then return end
  stray=true
  ns.after(5,flushStray)
end
-- Your profession skills by skill line (0 = not learned), read once per refresh; nil while the game
-- can't say. The client files some gear under newer numbers for the same skill.
local skillsAt,skills
function L.professions()
  if skillsAt==L.version then return skills end
  skillsAt,skills=L.version,nil
  local read=L.call(ns.profSkillSnapshot)
  if type(read)~="table" or not next(read) then return end
  local out={}
  for key,r in pairs(read) do
    local P=ns.P and ns.P[key]
    if not P or r.hidden or r.unavailable then return end
    out[P.skillLine]=(r.rank or 0)+(r.bonus or 0)
  end
  out[2938],out[2941]=out[164],out[202]
  skills=out
  return out
end
-- Your standing (1 Hated to 8 Exalted) with every faction some gear asks for, by English name; nil
-- while the game can't say. Read again after a reputation change, never at each one: a kill can
-- bring six.
local standings
local function readStandings()
  local names=ns.lootData and ns.lootData.factions
  if not names then return end
  local R=type(C_Reputation)=="table" and C_Reputation or {}
  local out,any={},false
  local unread
  for name,id in pairs(names) do
    local d=id>0 and L.call(R.GetFactionDataByID,id)
    local standing=type(d)=="table" and d.reaction
    if id>0 and not standing then local _,_,value=L.call(GetFactionInfoByID,id);standing=value end
    if type(standing)=="number" then out[name]=standing;any=true else unread=true end
  end
  if unread then
    local function add(name,standing)
      if type(name)=="string" and names[name] and not out[name] and type(standing)=="number" then out[name]=standing;any=true end
    end
    for i=1,math.min(300,tonumber((L.call(R.GetNumFactions))) or 0) do
      local d=L.call(R.GetFactionDataByIndex,i)
      if type(d)=="table" then add(d.name,d.reaction) end
    end
    for i=1,math.min(300,tonumber((L.call(GetNumFactions))) or 0) do
      local name,_,standing=L.call(GetFactionInfo,i);add(name,standing)
    end
  end
  return any and out or nil
end
function L.reputations()
  if standings==nil then standings=readStandings() or false end
  return standings or nil
end
local standingsDue
function L.factionsChanged()
  if standingsDue or standings==nil then return end
  standingsDue=true
  ns.after(2,function()
    standingsDue=nil
    local old=standings or {}
    standings=readStandings() or false
    for name in pairs(ns.lootData and ns.lootData.factions or {}) do
      if old[name]~=(standings and standings[name]) then L.refresh("UPDATE_FACTION") return end
    end
  end)
end
function L.context(overrides)
  local _,class=UnitClass("player")
  local _,race=L.call(UnitRace,"player")
  local ctx={class=class,race=race,faction=L.call(UnitFactionGroup,"player"),level=UnitLevel("player"),
    version=L.version,snapshot=L.snapshot(),proficiencies=L.proficiencies and L.proficiencies()}
  for key,value in pairs(overrides or {}) do ctx[key]=value end
  ctx.preview=class~=ctx.class or ctx.level~=UnitLevel("player") or ctx.faction~=L.call(UnitFactionGroup,"player")
  if ctx.preview and not (overrides and overrides.snapshot) then ctx.snapshot={slots={},equipmentKnown=false} end
  if ctx.class~=class then ctx.proficiencies={armor=1,armorKnown=false,weapons={},weaponKnown=false} end
  if not ctx.preview then 
    ctx.professions=ctx.professions or L.professions()
    ctx.reputation=ctx.reputation or L.reputations()
  end
  if L.profile then ctx.profile=L.profile(ctx) end
  return ctx
end
function L.debugLines()
  local d=ns.lootData or {}
  local p=L.profile and L.profile()
  return {"loot: build "..tostring(d.build or "unavailable")..", items "..tostring(d.coverage and d.coverage.items or 0),
    "loot profile: "..tostring(p and p.label or "unavailable").." ("..tostring(p and p.role or "-")..", from "..tostring(p and p.source or "-")..")"..", refresh "..tostring(L.lastReason or "none"),
    "loot APIs: item stats "..tostring(type(GetItemStats)=="function" or type(C_Item)=="table" and type(C_Item.GetItemStats)=="function"),
    "loot last comparison: "..tostring(L.lastComparison or "none"),
    string.format("loot refreshes: %d, last %.1f ms, longest %.1f ms; item data events %d (%d not ours)",
      L.flushes or 0,L.lastFlushMs or 0,L.worstFlushMs or 0,L.itemEvents or 0,L.strayEvents or 0),
    L.best and L.best.debugLine() or "loot best picks: not loaded"}
end
if type(CreateFrame)=="function" then
  local events=CreateFrame("Frame")
  for _,event in ipairs({"PLAYER_LOGIN","PLAYER_EQUIPMENT_CHANGED","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED",
    "ITEM_DATA_LOAD_RESULT","PLAYER_LEVEL_UP","SPELLS_CHANGED","SKILL_LINES_CHANGED","PLAYER_REGEN_ENABLED",
    "TRAIT_CONFIG_UPDATED","CHARACTER_POINTS_CHANGED","UPDATE_FACTION"}) do
    pcall(events.RegisterEvent,events,event)
  end
  if ns.perfWatch then ns.perfWatch(events, "Loot.lua") end
  events:SetScript("OnEvent",function(_,event,id)
    if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then L.itemData(event,id)
    elseif event=="UPDATE_FACTION" then L.factionsChanged()
    else L.refresh(event) end
  end)
end
