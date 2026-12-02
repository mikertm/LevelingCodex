-- Advisory priorities, not simulated output or claimed game conversion constants.
local _, ns = ...
local L=ns.loot
local ROLES={
  ["Melee damage"]={str=1,agi=1.2,sta=0.4,ap=0.5,feralAp=0.5,hit=8,crit=7,armor=0.002},
  ["Ranged damage"]={agi=2,str=0.1,sta=0.4,int=0.5,rap=0.5,ap=0.2,hit=8,crit=7,armor=0.003},
  ["Caster damage"]={int=1,sta=0.4,spi=0.5,sp=1.8,mp5=0.8,spellHit=8,spellCrit=6,spellPen=0.4,armor=0.003},
  Healer={int=1.3,sta=0.3,spi=0.8,sp=0.4,heal=1.4,mp5=1.5,spellCrit=5,armor=0.003},
  Tank={sta=1.3,armor=0.05,str=0.4,agi=0.6,defense=2,dodge=7,parry=6,block=4,blockValue=0.4,ap=0.1,hit=4,crit=2},
}
-- What a point of a stat does differs by class (Classic rules): Strength is 2 attack power for a
-- warrior, paladin, shaman or druid but 1 for a rogue or hunter; Agility is attack power only for
-- rogues, hunters and cat druids, and otherwise just crit (1% per 20) plus 2 armor; Intellect is
-- worth nothing to a warrior or rogue. These replace the role's weights for that class
-- (Michael, 2026-12-01: an Agility + Intellect plate belt read as an upgrade for his warrior).
local CLASS_ROLES={
  WARRIOR={
    ["Melee damage"]={str=1,agi=0.5,sta=0.4,ap=0.5,hit=8,crit=7,armor=0.002},
    Tank={sta=1.3,armor=0.05,str=0.7,agi=0.45,defense=2,dodge=7,parry=6,block=4,blockValue=0.4,ap=0.2,hit=4,crit=2},
  },
  PALADIN={
    ["Melee damage"]={str=1,agi=0.45,sta=0.4,int=0.15,ap=0.5,hit=8,crit=7,sp=0.2,armor=0.002},
    Tank={sta=1.3,armor=0.05,str=0.5,agi=0.4,int=0.3,defense=2,dodge=7,parry=6,block=4,blockValue=0.4,sp=0.3,ap=0.1,hit=4,crit=2},
  },
  SHAMAN={
    ["Melee damage"]={str=1,agi=0.5,sta=0.4,int=0.2,ap=0.5,hit=8,crit=7,armor=0.002},
  },
  ROGUE={
    ["Melee damage"]={agi=1.2,str=0.55,sta=0.4,ap=0.55,hit=8,crit=7,armor=0.002},
  },
  DRUID={
    ["Melee damage"]={str=1,agi=0.9,sta=0.4,ap=0.5,feralAp=0.5,hit=8,crit=7,armor=0.002},
    Tank={sta=1.3,armor=0.05,agi=0.7,str=0.5,defense=1,dodge=7,ap=0.2,feralAp=0.2,hit=4,crit=2},
  },
  HUNTER={
    ["Ranged damage"]={agi=2,str=0.05,sta=0.4,int=0.4,rap=0.5,ap=0.1,hit=8,crit=7,armor=0.003},
  },
}
L.roleWeights=function(class, role)
  local w=CLASS_ROLES[class] and CLASS_ROLES[class][role] or ROLES[role]
  if not w then return nil end
  local o={}; for k,v in pairs(w) do o[k]=v end; return o
end
-- Tanks: at level 40 with about 2,000 armor, 26 armor cuts physical damage taken about as much as
-- one Stamina adds health, so armor is 0.05 against Stamina's 1.3 (Michael, 2026-12-02: +132 armor
-- on plate gloves lost to +4 Str +2 Sta at 0.02). Green "+N Armor" lines count the same as base armor.
-- Talent trees by spec name ("Feral Cat" and "Feral Bear" are both the Feral Combat tree).
local function treeOf(spec)
  if not spec then return nil end
  if spec:find("^Feral") then return "Feral Combat" end
  return spec
end
-- Your spent talents' main tree, when the client lets us read them (at least 10 points and one
-- tree clearly ahead): the gear you need follows the talents you have, not a plan you made.
local liveCache
function L.liveTree(class)
  local now=GetTime and GetTime() or 0
  if liveCache and liveCache.class==class and liveCache.version==L.version and now-liveCache.at<5 then return liveCache.tree,liveCache.counts end
  local tree,counts=L.readLiveTree(class)
  liveCache={class=class,version=L.version,at=now,tree=tree,counts=counts}
  return tree,counts
end
function L.readLiveTree(class)
  local trees=ns.talentTrees and ns.talentTrees[class]
  local ranks=ns.traitRanks and ns.traitRanks()
  if type(trees)~="table" or type(ranks)~="table" then return nil end
  local byName={}
  for _,t in ipairs(trees.talents or {}) do byName[(t.name or ""):lower()]=trees.tabs[t.tab] end
  local counts,total={},0
  for name,rank in pairs(ranks) do
    local tree=type(name)=="string" and byName[name:lower()]
    if tree and type(rank)=="number" and rank>0 then counts[tree]=(counts[tree] or 0)+rank; total=total+rank end
  end
  if total<10 then return nil end
  local best,score,second=nil,-1,-1
  for tree,n in pairs(counts) do
    if n>score then second=score; best=tree; score=n elseif n>second then second=n end
  end
  if score<=second then return nil end
  return best,counts
end
-- The preset identities and roles can be used without loading the talent plans.
-- The native addon tests compare this list with TalentPaths.lua.
local MELEE, RANGED, CASTER, HEALER, TANK = "Melee damage", "Ranged damage", "Caster damage", "Healer", "Tank"
local presets = {
  DRUID = { {"guide", "Feral", MELEE}, {"balance", "Balance", CASTER}, {"cat", "Feral Cat", MELEE},
    {"bear", "Feral Bear", TANK}, {"resto", "Restoration", HEALER} },
  HUNTER = { {"guide", "Marksmanship", RANGED}, {"bm", "Beast Mastery", RANGED}, {"survival", "Survival", RANGED} },
  MAGE = { {"guide", "Frost", CASTER}, {"arcane", "Arcane", CASTER}, {"fire", "Fire", CASTER} },
  PALADIN = { {"guide", "Retribution", MELEE}, {"holy", "Holy", HEALER}, {"prot", "Protection", TANK} },
  PRIEST = { {"guide", "Shadow", CASTER}, {"disc", "Discipline", HEALER}, {"holy", "Holy", HEALER} },
  ROGUE = { {"guide", "Combat", MELEE}, {"assassination", "Assassination", MELEE}, {"subtlety", "Subtlety", MELEE} },
  SHAMAN = { {"guide", "Enhancement", MELEE}, {"elemental", "Elemental", CASTER}, {"resto", "Restoration", HEALER} },
  WARLOCK = { {"guide", "Affliction", CASTER}, {"demo", "Demonology", CASTER}, {"destro", "Destruction", CASTER} },
  WARRIOR = { {"guide", "Protection", TANK}, {"arms", "Arms", MELEE}, {"fury", "Fury", MELEE} },
}
local fallbackPaths = {}
for class, rows in pairs(presets) do
  local paths = {}
  for i, row in ipairs(rows) do
    paths[i] = { key = row[1], spec = row[2], role = row[3] }
  end
  fallbackPaths[class] = paths
end

function L.profilePaths(class, standalone)
  return (not standalone and ns.TALENT_PATHS and ns.TALENT_PATHS[class]) or fallbackPaths[class] or {}
end

local allowed={health=true,mana=true,hp5=true,mp5=true,spFire=true,spFrost=true,spShadow=true,spNature=true,
  spArcane=true,spHoly=true,haste=true,spellHaste=true,resist=true,resHoly=true,resFire=true,resNature=true,
  resFrost=true,resShadow=true,resArcane=true}
for _,weights in pairs(ROLES) do for key in pairs(weights) do allowed[key]=true end end
for _,roles in pairs(CLASS_ROLES) do for _,weights in pairs(roles) do for key in pairs(weights) do allowed[key]=true end end end
local function copy(t) local o={}; for k,v in pairs(t or {}) do o[k]=v end; return o end
local function class() local _,c=UnitClass("player"); return c end
local function validNumber(n) return type(n)=="number" and n==n and n>=0 and n<=10000 end
local function normalize(p)
  if type(p)~="table" or p.class~=class() or type(p.weights)~="table" then return nil,"Invalid class or weights" end
  local out={key="custom",class=p.class,label=tostring(p.label or "Custom"):gsub("[^%w _]",""):sub(1,32),
    role=p.role or "Custom",weights={},weapon={},custom=true,version=1}
  for k,v in pairs(p.weights) do if not allowed[k] or not validNumber(v) then return nil,"Invalid stat weight" end; out.weights[k]=v end
  for k,v in pairs(p.weapon or {}) do
    if k=="feral" then if type(v)~="boolean" then return nil,"Invalid weapon policy" end
    elseif not (k=="melee" or k=="ranged" or k=="speed" or k=="wand") or not validNumber(v) then return nil,"Invalid weapon policy" end
    out.weapon[k]=v
  end
  return out
end
function L.profile(ctx)
  ctx=ctx or {class=class()}
  local paths = L.profilePaths(ctx.class)
  if #paths == 0 then return nil end
  local saved=ns.charDB().lootProfile
  if ctx.class==class() and not ctx.profileKey and type(saved)=="table" then
    local p=normalize(saved); if p then return p end
  end
  local key=ctx.profileKey or (ctx.class==class() and ns.charDB().lootProfileKey)
  local path
  if not key and ctx.class==class() and ns.talentPath then path=ns.talentPath() end
  if path and path.custom then
    local counts={}
    for _,t in ipairs(ns.talentPlan and ns.talentPlan() or {}) do counts[t.tree]=(counts[t.tree] or 0)+t.to-t.from+1 end
    local best,score,tied=nil,-1,false
    for tree,n in pairs(counts) do if n>score then best=tree;score=n;tied=false elseif n==score then tied=true end end
    if not tied then
      for _,p in ipairs(paths) do
        if p.spec==best then path=p; break end
      end
    end
    if path.custom then path=nil end
  end
  for _,p in ipairs(paths) do
    if p.key==(key or (path and path.key) or "guide") then path=p; break end
  end
  -- Automatic: the tree you have actually spent your talents in wins over the planned path.
  local source="path"
  if not key and ctx.class==class() then
    local live=L.liveTree(ctx.class)
    if live and treeOf(path and path.spec)~=live then
      for _,p in ipairs(paths) do
        if treeOf(p.spec)==live then path=p; source="talents"; break end
      end
    elseif live then source="talents" end
  end
  path=path or {key="guide",spec="Leveling",role="Caster damage"}
  local role=ROLES[path.role] and path.role or "Caster damage"
  local weights=L.roleWeights(ctx.class,role)
  local feral=ctx.class=="DRUID" and (path.spec or ""):find("Feral")~=nil
  local weapon={melee=(role=="Melee damage" or role=="Tank") and 4 or 0,
    ranged=role=="Ranged damage" and 6 or 0,feral=feral,
    -- A wand is a leveling caster's steady damage: its DPS counts (a healer less).
    wand=role=="Caster damage" and 1 or role=="Healer" and 0.5 or 0}
  local school=({Fire="Fire",Frost="Frost",Shadow="Shadow",Balance="Nature",Elemental="Nature",Arcane="Arcane"})[path.spec]
  if school then weights["sp"..school]=weights.sp or 0 end
  return {key=path.key,class=ctx.class,label=path.spec or "Leveling",role=role,weights=weights,weapon=weapon,version=ns.talentVersion or 0,source=source,
    note="Advisory leveling priorities. A score change is not a damage or healing percentage."}
end
function L.setProfile(value)
  if value==nil then L.resetProfile(); return true end
  if type(value)=="string" then
    for _,p in ipairs(L.profilePaths(class())) do
      if p.key==value then ns.charDB().lootProfile=nil; ns.charDB().lootProfileKey=value; L.refresh("loot profile"); return true end
    end
    return false,"Unknown profile"
  end
  local p,err=normalize(value)
  if not p then return false,err end
  ns.charDB().lootProfile=p; ns.charDB().lootProfileKey=nil; L.refresh("custom loot profile"); return true
end
function L.resetProfile()
  ns.charDB().lootProfile=nil; ns.charDB().lootProfileKey=nil; L.refresh("automatic loot profile")
end
local function checksum(s) local n=1; for i=1,#s do n=(n*31+s:byte(i))%65521 end; return n end
function L.profileCode()
  local p=L.profile();if not p then return "" end; local fields={p.label}
  local keys={}; for k in pairs(p.weights) do keys[#keys+1]=k end; table.sort(keys)
  for _,k in ipairs(keys) do fields[#fields+1]=k.."="..p.weights[k] end
  for _,k in ipairs({"melee","ranged","speed","wand"}) do if p.weapon[k] then fields[#fields+1]="w_"..k.."="..p.weapon[k] end end
  fields[#fields+1]="feral="..(p.weapon.feral and "1" or "0")
  local payload=table.concat(fields,";")
  return "LCL1-"..p.class.."-"..payload.."-"..checksum(payload)
end
function L.readProfileCode(code)
  if type(code)~="string" or #code>4096 then return false,"Profile code is too long" end
  local c,payload,check=code:match("^LCL1%-(%u+)%-(.*)%-(%d+)$")
  if c~=class() or not payload or checksum(payload)~=tonumber(check) then return false,"Invalid profile code or class" end
  local p={class=c,label=payload:match("^([^;]*)"),weights={},weapon={}}
  local n=0
  for field in payload:gmatch("[^;]+") do
    n=n+1
    if n>1 then
      local k,v=field:match("^([%w_]+)=([%d%.eE%+%-]+)$")
      if not k then return false,"Invalid profile field" end
      if k=="feral" then if v~="0" and v~="1" then return false,"Invalid feral flag" end; p.weapon.feral=v=="1"
      else
        local n=tonumber(v)
        if not validNumber(n) then return false,"Invalid numeric profile field" end
        if k:sub(1,2)=="w_" then p.weapon[k:sub(3)]=n else p.weights[k]=n end
      end
    end
  end
  return L.setProfile(p)
end
L.profileStatKeys=allowed
