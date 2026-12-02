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
-- Per-spec weights for WoW: Forever (audit 2026-12-02, tools/audits/2026-12-02-gear-stat-weights.md).
-- The base numbers are the level 60 stat weights wowhandbook.com publishes for each Forever spec
-- (client 1.60.1.70862-71139): physical specs per point of attack power, tanks per Stamina,
-- casters per spell power, healers per healing power; hit and crit per 1% (Forever merges melee,
-- ranged and spell hit into one Hit stat and crit into one Crit, so both keys count the same).
-- The client's ChrClasses agree with Classic: Strength is 2 AP for warriors, paladins, shamans and
-- druids, 1 for rogues and hunters; Agility is AP only for rogues, hunters (and 2 ranged AP) and
-- cat druids, otherwise crit and armor. `apAgi` is that melee AP per Agility (the rest of an
-- Agility weight is its crit share). Armor: none on those pages; tanks get 0.04 per armor against
-- Stamina's 1 (about 25 armor per Stamina at level 40), bears 0.1 (Dire Bear multiplies item armor).
-- `talents` adds what a Forever talent converts once the path (or your spent talents) takes it.
local SPECS={
  WARRIOR={
    Arms={kind="melee",w={ap=1,str=2.2,agi=1.82,sta=0.4,hit=45.9,crit=33.04,armor=0.01},dps=14},
    Fury={kind="melee",w={ap=1,str=2.2,agi=2.25,sta=0.4,hit=22.9,crit=40.88,armor=0.01},dps=14},
    Protection={kind="tank",w={sta=1,str=0.54,agi=0.57,ap=0.27,hit=9.83,crit=7.06,defense=1.5,dodge=4.35,
      parry=4.67,block=1.5,blockValue=0.1,armor=0.04},dps=3.78},
  },
  PALADIN={
    Retribution={kind="melee",w={ap=1,str=2.43,agi=2.07,sta=0.4,sp=2.64,spHoly=2.64,hit=57.86,crit=40,int=0.3,mp5=1,armor=0.01},dps=14,
      talents={{name="Champion of the Light",stat="int",per="sp",pct=60}}},
    Protection={kind="tank",w={sta=1,sp=1,spHoly=1,str=0.54,agi=0.57,ap=0.27,defense=1.5,dodge=4.35,parry=4.67,block=2,
      blockValue=0.15,int=0.3,mp5=0.5,hit=5,crit=3,armor=0.044},dps=3.78},
    Holy={kind="healer",w={heal=1,crit=7,mp5=0.7,int=0.45,spi=0.15,sta=0.1,armor=0.002}},
  },
  HUNTER={
    ["Beast Mastery"]={kind="ranged",apAgi=1,rapAgi=2,w={ap=1,rap=1,agi=2.77,int=1.12,sta=0.4,crit=26.35,hit=22.94,str=0.05,armor=0.01},dps=14,melee=2},
    Marksmanship={kind="ranged",apAgi=1,rapAgi=2,w={ap=1,rap=1,agi=2.83,int=1.08,sta=0.4,crit=31.5,hit=23.75,str=0.05,armor=0.01},dps=14,melee=2},
    Survival={kind="ranged",apAgi=1,rapAgi=2,w={ap=1,rap=1,agi=3.1,int=1.09,sta=0.4,crit=31.33,hit=21.91,str=0.1,armor=0.01},dps=14,melee=3},
  },
  ROGUE={
    Combat={kind="melee",apAgi=1,w={ap=1,agi=1.96,str=1.1,sta=0.4,hit=24.2,crit=23.8,armor=0.01},dps=14},
    Assassination={kind="melee",apAgi=1,w={ap=1,agi=2.06,str=1.1,sta=0.4,hit=28,crit=28.28,armor=0.01},dps=14},
    Subtlety={kind="melee",apAgi=1,w={ap=1,agi=1.93,str=1.1,sta=0.4,hit=21.2,crit=22.82,armor=0.01},dps=14},
  },
  PRIEST={
    Holy={kind="healer",w={heal=1,crit=4.2,mp5=0.6,int=0.35,spi=0.3,sta=0.1,armor=0.002},
      talents={{name="Spiritual Guidance",stat="spi",per="heal",pct=25}}},
    Discipline={kind="healer",w={heal=1,crit=9.8,mp5=0.4,int=0.2,spi=0.15,sta=0.1,armor=0.002}},
    -- Spirit Tap doubles Spirit after each kill while leveling.
    Shadow={kind="caster",w={sp=1,spShadow=1,crit=11.76,hit=11.4,mp5=0.3,int=0.24,sta=0.15,spi=0.35,armor=0.002}},
  },
  SHAMAN={
    -- Forever's Mental Dexterity turns Intellect into attack power; its share of Intellect is added by rank.
    Enhancement={kind="melee",w={ap=1,str=2.2,agi=1.32,int=0.34,sta=0.4,hit=52,crit=33.88,sp=0.3,spNature=0.3,mp5=0.5,armor=0.01},dps=14,
      talents={{name="Mental Dexterity",stat="int",per="ap",pct=150,mult=1.1}}},
    Elemental={kind="caster",w={sp=1,spNature=0.8,spFire=0.2,hit=11.8,crit=8.54,spellPen=0.5,int=0.19,sta=0.15,armor=0.002}},
    Restoration={kind="healer",w={heal=1,crit=6,mp5=0.6,int=0.4,spi=0.35,sta=0.1,armor=0.002}},
  },
  MAGE={
    Frost={kind="caster",w={sp=1,spFrost=1,hit=14,crit=7.98,spellPen=0.5,int=0.37,sta=0.15,armor=0.002}},
    Fire={kind="caster",w={sp=1,spFire=1,hit=17.9,crit=11.34,spellPen=0.5,int=0.34,sta=0.15,armor=0.002}},
    Arcane={kind="caster",w={sp=1,spArcane=1,hit=14.7,crit=10.36,spellPen=0.5,int=0.83,sta=0.15,armor=0.002}},
  },
  WARLOCK={
    Affliction={kind="caster",w={sp=1,spShadow=1,crit=9.24,hit=8.7,spellPen=0.5,int=0.4,spi=0.19,sta=0.15,armor=0.002}},
    Demonology={kind="caster",w={sp=1,spShadow=0.5,spFire=0.5,hit=14,crit=7.84,spellPen=0.5,int=0.32,mp5=0.28,sta=0.15,armor=0.002}},
    Destruction={kind="caster",w={sp=1,spShadow=0.5,spFire=0.5,hit=11.5,crit=9.1,spellPen=0.5,int=0.36,sta=0.15,armor=0.002}},
  },
  DRUID={
    Balance={kind="caster",w={sp=1,spArcane=0.6,spNature=0.4,hit=14.5,crit=10.64,int=0.2,sta=0.15,armor=0.002}},
    ["Feral Cat"]={kind="melee",apAgi=1,feral=true,w={ap=1,feralAp=1,agi=2.47,str=2.42,sta=0.4,crit=25.13,hit=20.56,armor=0.01}},
    ["Feral Bear"]={kind="tank",feral=true,w={sta=1,agi=0.6,str=0.54,ap=0.27,feralAp=0.27,hit=9.83,crit=7.06,dodge=4.35,defense=1.5,armor=0.1}},
    Restoration={kind="healer",w={heal=1,crit=3,mp5=0.6,spi=0.45,int=0.35,sta=0.1,armor=0.002}},
  },
}
SPECS.DRUID.Feral=SPECS.DRUID["Feral Cat"]
-- Questing alone is not a raid: no raid buffs inflate crit, mobs are your level, and downtime and
-- survival matter. Hit, crit and Agility's crit share count 70%; casters and healers value Intellect,
-- Spirit and Stamina more (less drinking, fewer deaths) and spell penetration little.
local LEVELING={crit=0.7,caster={int=0.2,spi=0.15,sta=0.25,mp5=0.3},spellPen=0.1,physicalSta=0.1}
L.SPECS=SPECS
local function talentPct(class, name, fallback)
  local tree=ns.talentTrees and ns.talentTrees[class]
  for _,t in ipairs(tree and tree.talents or {}) do
    if t.name==name then
      local n=tonumber((t.tip or ""):match("(%d+)%% of your"))
      return n or fallback, t.max
    end
  end
  return fallback
end
-- Weights for a class and spec at its talent ranks (rankOf(name) -> rank, max; nil = full).
function L.specWeights(class, spec, rankOf)
  local s=SPECS[class] and SPECS[class][spec]
  if not s then return nil end
  local w={}
  for k,v in pairs(s.w) do w[k]=v end
  local f=LEVELING.crit
  -- Agility's crit share (the rest of it is attack power) counts like crit.
  if w.agi then
    local apPart=(s.apAgi or 0)*(w.ap or 0)+(s.rapAgi or 0)*(w.rap or 0)*0.5
    w.agi=math.min(w.agi,apPart)+math.max(0,w.agi-apPart)*f
  end
  if w.hit then w.hit=w.hit*f end
  if w.crit then w.crit=w.crit*f end
  -- One Hit and one Crit in Forever: spell and melee lines count the same.
  w.spellHit=w.hit; w.spellCrit=w.crit
  if s.kind=="caster" or s.kind=="healer" then
    for k,v in pairs(LEVELING.caster) do w[k]=(w[k] or 0)+v end
    if w.spellPen then w.spellPen=w.spellPen*LEVELING.spellPen end
  else
    w.sta=(w.sta or 0)+LEVELING.physicalSta
  end
  for _,t in ipairs(s.talents or {}) do
    local pct,max=talentPct(class,t.name,t.pct)
    local rank,rmax=1,1
    if rankOf then rank,rmax=rankOf(t.name); rank=rank or 0; rmax=rmax or max or 5 end
    local frac=rmax>0 and math.min(1,rank/rmax) or 0
    if frac>0 then w[t.stat]=(w[t.stat] or 0)+pct/100*frac*(w[t.per] or 0)*(t.mult or 1) end
  end
  return w,s
end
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
for _,specs in pairs(SPECS) do for _,sp in pairs(specs) do for key in pairs(sp.w) do allowed[key]=true end end end
allowed.spellHit=true; allowed.spellCrit=true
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
        if treeOf(p.spec)==best then path=p; break end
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
  -- Talent ranks: your spent talents when this is your own automatic profile, else the path's plan
  -- up to the level being scored (the guide path's plan is Data.lua's).
  local live=source=="talents" and ns.traitRanks and ns.traitRanks()
  local plan=path.plan or (path.key=="guide" and LevelingCodexData and LevelingCodexData[ctx.class] and LevelingCodexData[ctx.class].plan)
  local lvl=ctx.level or 60
  local function rankOf(name)
    local max
    for _,t in ipairs(type(plan)=="table" and plan or {}) do if t.name==name then max=t.max end end
    if live then return live[name:lower()] or 0, max end
    local r=0
    for _,t in ipairs(type(plan)=="table" and plan or {}) do
      if t.name==name and (t.from or 99)<=lvl then r=r+math.min(t.to or t.from,lvl)-t.from+1 end
    end
    return r, max
  end
  local weights,spec=L.specWeights(ctx.class,path.spec,rankOf)
  if not weights then weights=copy(ROLES[role]) end
  local feral=ctx.class=="DRUID" and ((spec and spec.feral) or (path.spec or ""):find("Feral")~=nil)
  local weapon
  if spec then
    weapon={melee=spec.kind=="ranged" and (spec.melee or 0) or (spec.dps or 0),ranged=spec.kind=="ranged" and spec.dps or 0,feral=feral,
      -- A wand is a leveling caster's steady damage between casts: its DPS counts (a healer's less).
      wand=spec.kind=="caster" and 1 or spec.kind=="healer" and 0.5 or 0}
  else
    weapon={melee=(role=="Melee damage" or role=="Tank") and 4 or 0,
      ranged=role=="Ranged damage" and 6 or 0,feral=feral,
      wand=role=="Caster damage" and 1 or role=="Healer" and 0.5 or 0}
    local school=({Fire="Fire",Frost="Frost",Shadow="Shadow",Balance="Nature",Elemental="Nature",Arcane="Arcane"})[path.spec]
    if school then weights["sp"..school]=weights.sp or 0 end
  end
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
