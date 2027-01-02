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
-- Per-spec weights for WoW: Forever (tools/audits/2026-12-23-loot-gear-audit.md, "Second pass").
-- Level 60 values, the middle of three simulators for build 1.60.1.71542 (wowhandbook.com,
-- neverff.com, mythicsim.com): physical specs per point of attack power, tanks per Stamina, casters
-- per spell power, healers per healing power; crit and hit per 1%.
-- What the published numbers bundle is taken apart here, because a level 20 character has neither
-- a raid's buffs nor a full talent tree:
--   Blessing of Kings (the published 2.2 Strength is 2 x 1.1) is left out.
--   Agility is worked out: `apAgi` attack power plus its crit (`critAgi`, else crit, over the
--   Agility 1% costs at your level) plus, for a tank, its dodge.
--   `mults` (a stat is worth N% more), `talents` (a stat turns into another) and `hitTalents` (hit
--   you have already, against the cap) come in by rank.
-- Armor isn't on those pages: tanks get 0.04 per armor against Stamina's 1, bears 0.12. The pages
-- weigh a tank's threat fully; here it counts two thirds, since a tank picks gear to live first.
-- `weapon`: dps = a point of weapon DPS (14 when all your damage follows the main hand; less for
-- dual wielders and for damage that follows attack power only); off = what an off-hand weapon's DPS
-- is worth next to the main hand's (half damage, more misses), offTalent = the talent that raises
-- it; share = the part of your damage that strikes for weapon damage, where a slow weapon hits
-- harder (ref = the speed that part is measured at); dagger = what a non-dagger is worth to a build
-- whose attacks need daggers; daggerSpeed = a dagger's speed counts this much more (Hemorrhage hits
-- for 210% with one, 145% without); twoHand = a talent for two-handers; swing = seconds a swing
-- (a druid's form sets it: 1 for a cat, 2.5 for a bear, whatever the weapon's speed).
local ARMS2H={name="Two-Handed Weapon Specialization",pct=6}
local SPECS={
  WARRIOR={
    Arms={kind="melee",front=true,w={ap=1,str=2,sta=0.4,hit=39,crit=29.5,armor=0.01},
      weapon={dps=14,off=0.27,offTalent={name="Dual Wield Specialization",add=0.1},share=0.35,ref=3.4,twoHand=ARMS2H}},
    Fury={kind="melee",front=true,w={ap=1,str=2,sta=0.4,hit=35,crit=33.5,armor=0.01},
      weapon={dps=10,off=0.35,offTalent={name="Dual Wield Specialization",add=0.1},share=0.2,ref=2.6}},
    Protection={kind="tank",w={sta=1,str=0.7,ap=0.35,hit=12.8,crit=9.2,defense=1.5,dodge=4.35,
      parry=4.67,block=1.5,blockValue=0.1,armor=0.04},weapon={dps=4.9,off=0.27}},
  },
  PALADIN={
    Retribution={kind="melee",front=true,critAgi=38,w={ap=1,str=2,sta=0.4,sp=1.97,spHoly=1.81,hit=52,crit=40.5,int=0.15,mp5=0.5,armor=0.01},
      weapon={dps=14,share=0.3,ref=3.4,twoHand=ARMS2H},
      mults={{name="Divine Strength",stat="str",pct=10},{name="Divine Intellect",stat="int",pct=10}},
      talents={{name="Champion of the Light",stat="int",per="sp",pct=60}},hitTalents={{name="Precision",pct=3}}},
    Protection={kind="tank",w={sta=1,sp=1.3,spHoly=1.3,str=0.7,ap=0.35,defense=1.5,dodge=4.35,parry=4.67,block=2,
      blockValue=0.15,int=0.3,mp5=0.5,hit=9,crit=5.2,armor=0.044},weapon={dps=4.9},
      mults={{name="Divine Strength",stat="str",pct=10},{name="Divine Intellect",stat="int",pct=10}},hitTalents={{name="Precision",pct=3}}},
    Holy={kind="healer",haste=0.5,w={heal=1,crit=25,mp5=1.8,int=1.8,spi=0.4,sta=0.1,armor=0.002},
      mults={{name="Divine Intellect",stat="int",pct=10}}},
  },
  HUNTER={
    ["Beast Mastery"]={kind="ranged",apAgi=2,w={ap=1,rap=1,int=0.15,sta=0.4,crit=37,hit=36,mp5=0.5,str=0.05,armor=0.01},
      weapon={dps=9.5,melee=1.5,off=0.3,share=0.2,ref=2.8},
      talents={{name="Careful Aim",stat="int",per="ap",pct=100}}},
    Marksmanship={kind="ranged",apAgi=2,w={ap=1,rap=1,int=0.15,sta=0.4,crit=37.5,hit=37,mp5=0.7,str=0.05,armor=0.01},
      weapon={dps=10,melee=1.5,off=0.3,share=0.3,ref=2.8},
      talents={{name="Careful Aim",stat="int",per="ap",pct=100}}},
    -- Our path shoots and weaves melee, so both weapons count.
    Survival={kind="ranged",apAgi=2,w={ap=1,rap=1,int=0.15,sta=0.4,crit=27.5,hit=35,mp5=1,str=0.4,armor=0.01},
      weapon={dps=7,melee=6,off=0.3,offTalent={name="Predator's Edge",add=0.15},share=0.2,ref=2.8},
      mults={{name="Lightning Reflexes",stat="agi",pct=15}},
      talents={{name="Careful Aim",stat="int",per="ap",pct=100}},hitTalents={{name="Surefooted",pct=3}}},
  },
  ROGUE={
    Combat={kind="melee",apAgi=1,w={ap=1,str=1,sta=0.4,hit=17,crit=19.4,armor=0.01},
      weapon={dps=9.5,off=0.35,offTalent={name="Dual Wield Specialization",add=0.35},share=0.35,ref=2.6},hitTalents={{name="Precision",pct=3}}},
    Assassination={kind="melee",apAgi=1,w={ap=1,str=1,sta=0.4,hit=21.5,crit=27,armor=0.01},
      weapon={dps=7.5,off=0.4,share=0.35,ref=1.7,dagger=0.6},hitTalents={{name="Precision",pct=3}}},
    Subtlety={kind="melee",apAgi=1,w={ap=1,str=1,sta=0.4,hit=18.7,crit=19,armor=0.01},
      weapon={dps=7.7,off=0.4,share=0.4,ref=2.6,daggerSpeed=1.45},hitTalents={{name="Precision",pct=3}}},
  },
  -- Healers' mana stats: the published values were raised a lot in December (a fight that empties your
  -- mana); these are the middle of the site's two versions.
  PRIEST={
    Holy={kind="healer",w={heal=1,crit=6.8,mp5=1.37,int=1,spi=0.55,sta=0.1,armor=0.002},
      mults={{name="Mental Strength",stat="int",pct=10}},
      talents={{name="Spiritual Guidance",stat="spi",per="heal",pct=25}}},
    Discipline={kind="healer",w={heal=1,crit=9.8,mp5=0.9,int=0.8,spi=0.55,sta=0.1,armor=0.002},
      mults={{name="Mental Strength",stat="int",pct=10}}},
    -- Spirit Tap doubles Spirit after each kill while leveling.
    Shadow={kind="caster",haste=0.5,w={sp=1,spShadow=1,crit=12.7,hit=12.2,mp5=0.1,int=0.27,sta=0.15,spi=0.2,armor=0.002},
      hitTalents={{name="Shadow Focus",pct=5}}},
  },
  SHAMAN={
    -- Mental Dexterity (attack power) and Mental Quickness (spell power) make Intellect a damage stat.
    Enhancement={kind="melee",front=true,critAgi=31,w={ap=1,str=2,int=0.2,sta=0.4,hit=65,crit=42.5,sp=1.6,spNature=0.96,spFire=0.64,mp5=0.5,armor=0.01},
      weapon={dps=14,share=0.3,ref=3.4},
      mults={{name="Ancestral Knowledge",stat="int",pct=10}},
      talents={{name="Mental Dexterity",stat="int",per="ap",pct=100},{name="Mental Quickness",stat="int",per="sp",pct=30}},
      hitTalents={{name="Tidal Focus",pct=5}}},
    Elemental={kind="caster",haste=1,w={sp=1,spNature=0.89,spFire=0.11,hit=12.9,crit=8.6,spellPen=0.5,int=0.17,sta=0.15,armor=0.002},
      hitTalents={{name="Tidal Focus",pct=5}}},
    Restoration={kind="healer",w={heal=1,crit=5.8,mp5=1.5,int=1.15,spi=0.6,sta=0.1,armor=0.002}},
  },
  MAGE={
    Frost={kind="caster",haste=1,w={sp=1,spFrost=0.9,spArcane=0.1,hit=13,crit=7.8,spellPen=0.5,int=0.18,sta=0.15,armor=0.002},
      hitTalents={{name="Precision",pct=6}}},
    Fire={kind="caster",haste=0.8,w={sp=1,spFire=0.9,spArcane=0.1,hit=13.8,crit=10.5,spellPen=0.5,int=0.46,spi=0.24,mp5=0.31,sta=0.15,armor=0.002},
      hitTalents={{name="Precision",pct=6}}},
    -- Arcane Blast turns Intellect into spell damage (up to 48% of it), and a raid fight spends all
    -- your mana, so the published weights count mana already; alone it matters less (`solo`).
    Arcane={kind="caster",haste=1.2,countsMana=true,w={sp=1,spArcane=0.85,spFire=0.15,hit=16.5,crit=10.2,spellPen=0.5,int=0.6,spi=0.9,mp5=1.1,sta=0.15,armor=0.002},
      solo={spi=0.45,mp5=0.7},talents={{name="Arcane Blast",stat="int",per="sp",fixed=40}},
      mults={{name="Arcane Mind",stat="int",pct=10}},hitTalents={{name="Precision",pct=6}}},
  },
  WARLOCK={
    Affliction={kind="caster",haste=0.5,w={sp=1,spShadow=0.9,spFire=0.1,crit=9.8,hit=9,spellPen=0.5,int=0.36,spi=0.13,mp5=0.35,sta=0.15,armor=0.002},
      hitTalents={{name="Suppression",pct=5}}},
    Demonology={kind="caster",haste=1,w={sp=1,spShadow=0.82,spFire=0.18,hit=11.3,crit=9.1,spellPen=0.5,int=0.36,spi=0.1,mp5=0.29,sta=0.15,armor=0.002},
      mults={{name="Demonic Embrace",stat="sta",pct=15}},hitTalents={{name="Suppression",pct=5}}},
    -- Shadow Bolt is the filler until Incinerate (Fire) takes its place.
    Destruction={kind="caster",haste=1,w={sp=1,spShadow=0.6,spFire=0.4,hit=10,crit=9.2,spellPen=0.5,int=0.32,spi=0.12,mp5=0.3,sta=0.15,armor=0.002},
      swap={name="Incinerate",w={spFire=0.7,spShadow=0.3}},
      hitTalents={{name="Suppression",pct=5}}},
  },
  DRUID={
    Balance={kind="caster",haste=1,w={sp=1,spArcane=0.65,spNature=0.35,hit=10.3,crit=8.6,int=0.2,sta=0.15,armor=0.002},
      mults={{name="Heart of the Wild",stat="int",pct=10}},hitTalents={{name="Nature's Reach",pct=4}}},
    -- Forever: in Cat and Bear Form your auto attacks and weapon abilities use the equipped weapon's
    -- DPS, and its chance on hit works. Bleeds follow attack power only, so a cat gets less from it.
    ["Feral Cat"]={kind="melee",apAgi=1,w={ap=1,feralAp=1,str=2,sta=0.4,crit=26,hit=15,armor=0.01},
      weapon={dps=8,swing=1},mults={{name="Heart of the Wild",stat="str",pct=10}}},
    ["Feral Bear"]={kind="tank",w={sta=1,str=0.7,ap=0.35,feralAp=0.35,hit=12.8,crit=9.2,dodge=4.35,defense=1.5,armor=0.12},
      weapon={dps=4.9,swing=2.5},mults={{name="Heart of the Wild",stat="sta",pct=20}}},
    Restoration={kind="healer",w={heal=1,crit=5.3,mp5=1.45,spi=0.78,int=0.9,sta=0.1,armor=0.002},
      mults={{name="Living Spirit",stat="spi",pct=15},{name="Heart of the Wild",stat="int",pct=10}}},
  },
}
SPECS.DRUID.Feral=SPECS.DRUID["Feral Cat"]
-- Questing alone is not a raid. Without a raid's attack power buffs a physical crit is worth a little
-- less (a tank's threat stats less still); a spell's crit grows with the spell itself, which the level
-- share below counts already (tools/audits/2027-01-02-gear-scoring-vs-addons.md). Downtime and survival matter. Casters and healers value Intellect, Spirit and Stamina more (less drinking,
-- fewer deaths) and spell penetration little; at 60, where groups heal you, half as much.
local LEVELING={crit={caster=1,healer=1,tank=0.7},physicalCrit=0.85,caster={int=0.3,spi=0.15,sta=0.25,mp5=0.4},spellPen=0.1,physicalSta=0.1,frontSta=0.3}
-- 1% crit, hit or dodge is a share of what you do, so it is worth less the lower your level, while a
-- point of Strength, spell power or Stamina is worth the same. How fast it grows, measured on the
-- game's own numbers: weapon DPS and attack power (physical), the base damage of each spell rank
-- (casters and healers), health (what dodging saves you).
local PERCENT={hit=1,crit=1}
local AVOID={"dodge","parry","block","defense"}
local function levelShare(level,kind)
  local x=kind=="avoid" and 1.7 or (kind=="caster" or kind=="healer") and 2 or 1.3
  return (math.max(1,math.min(60,level or 60))/60)^x
end
-- Agility for 1% crit and 1% dodge at level 60 in Forever; a low level needs far less.
local CRIT_AGI={ROGUE=29,HUNTER=53}
local DODGE_AGI={ROGUE=14.5,HUNTER=26}
local function agiPer(at60,level) return 4+(at60-4)*(math.max(1,math.min(60,level or 60))-1)/59 end
L.SPECS=SPECS
L.levelShare=levelShare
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
-- Weights for a class and spec at its talent ranks (rankOf(name) -> rank, max; nil = full) and
-- level (nil = 60). Returns weights, the spec, the weapon policy, the hit % from talents.
function L.specWeights(class, spec, rankOf, level)
  local s=SPECS[class] and SPECS[class][spec]
  if not s then return nil end
  level=level or 60
  local function share(name)
    local _,max=talentPct(class,name)
    local rank,rmax=1,1
    if rankOf then rank,rmax=rankOf(name); rank=rank or 0; rmax=rmax or max or 5 end
    return rmax>0 and math.min(1,rank/rmax) or 0
  end
  local w={}
  for k,v in pairs(s.w) do w[k]=v end
  if level<60 then for k,v in pairs(s.solo or {}) do w[k]=v end end
  if s.swap and share(s.swap.name)>0 then for k,v in pairs(s.swap.w) do w[k]=v end end
  local at=levelShare(level,s.kind)*(LEVELING.crit[s.kind] or LEVELING.physicalCrit)
  for k in pairs(PERCENT) do if w[k] then w[k]=w[k]*at end end
  for _,k in ipairs(AVOID) do if w[k] then w[k]=w[k]*levelShare(level,"avoid") end end
  if s.kind=="caster" or s.kind=="healer" then
    local f=level>=60 and 0.5 or 1
    -- A healer's own weights already count the mana.
    for k,v in pairs(LEVELING.caster) do if s.kind=="caster" and not s.countsMana or k=="sta" then w[k]=(w[k] or 0)+v*f end end
    if w.spellPen then w.spellPen=w.spellPen*LEVELING.spellPen end
  else
    w.sta=(w.sta or 0)+LEVELING.physicalSta
    -- Plate and mail fighters take every hit of a quest fight themselves (no kiting, no stealth).
    if s.front and level<60 then w.sta=w.sta+LEVELING.frontSta end
    -- Agility: attack power, crit, a tank's dodge, and 2 armor.
    local crit=s.critAgi and s.critAgi*at or w.crit or 0
    w.agi=(s.apAgi or 0)*(w.ap or 0)+crit/agiPer(CRIT_AGI[class] or 20,level)
      +(w.dodge or 0)/agiPer(DODGE_AGI[class] or 20,level)+2*(w.armor or 0)
  end
  -- 1% attack and casting speed (a few level 60 pieces), against 1% crit at the same level: a crit
  -- doubles a swing and haste leaves your abilities' cooldowns alone. Casters carry their own
  -- `haste`: even with crit where a crit doubles the spell, half where damage over time does the work.
  w.haste=(w.crit or 0)*(s.haste or ({caster=1,healer=1,tank=0.5})[s.kind] or 0.65)
  -- One Hit and one Crit in Forever: spell and melee lines count the same.
  w.spellHit=w.hit; w.spellCrit=w.crit
  for _,t in ipairs(s.talents or {}) do
    local pct=t.fixed or talentPct(class,t.name,t.pct)
    local frac=share(t.name)
    if frac>0 then w[t.stat]=(w[t.stat] or 0)+pct/100*frac*(w[t.per] or 0) end
  end
  for _,t in ipairs(s.mults or {}) do
    if w[t.stat] then w[t.stat]=w[t.stat]*(1+t.pct/100*share(t.name)) end
  end
  for k,v in pairs(w) do w[k]=math.floor(v*1000+0.5)/1000 end
  -- What the weapon itself is worth.
  local d=s.weapon or {}
  local ranged=s.kind=="ranged"
  local weapon={melee=ranged and (d.melee or 0) or d.dps or 0,ranged=ranged and d.dps or 0,
    off=(d.off or 0.27)+(d.offTalent and d.offTalent.add*share(d.offTalent.name) or 0),
    share=d.share,ref=d.ref,
    -- before 40 a dagger build still solos with Sinister Strike
    dagger=d.dagger and (level<40 and 0.85 or d.dagger) or nil,daggerSpeed=d.daggerSpeed,
    twoHand=d.twoHand and 1+d.twoHand.pct/100*share(d.twoHand.name) or nil,swing=d.swing,
    -- A wand is a leveling caster's steady damage between casts: its DPS counts (a healer's less).
    wand=s.kind=="caster" and 1 or s.kind=="healer" and 0.5 or 0}
  -- Hit your talents already give, against the cap.
  local hit=0
  for _,t in ipairs(s.hitTalents or {}) do hit=hit+t.pct*share(t.name) end
  return w,s,weapon,hit
end
-- Talent trees by spec name ("Feral Cat" and "Feral Bear" are both the Feral Combat tree).
local function treeOf(spec)
  if not spec then return nil end
  if spec:find("^Feral") then return "Feral Combat" end
  return spec
end
-- Your spent talents' main tree, when the client lets us read them (at least 5 points and one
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
  if total<5 then return nil end
  local best,score,second=nil,-1,-1
  for tree,n in pairs(counts) do
    if n>score then second=score; best=tree; score=n elseif n>second then second=n end
  end
  if score<=second then return nil end
  return best,counts
end
-- Are your spent talents the path's own first points (60% of them or more)? Some paths start in
-- another tree (the Holy priest's 24-38 is mostly Discipline): following one is no change of build.
-- Only a tree of another role 6+ points ahead of the path's own says what you play now (Holy
-- paladins quest as Retribution until about 27).
local function follows(path,plan,ranks,counts,paths,live)
  if type(plan)~="table" or not ranks or not counts then return false end
  if (counts[live] or 0)-(counts[treeOf(path.spec)] or 0)>=6 then
    for _,p in ipairs(paths) do if treeOf(p.spec)==live and p.role~=path.role then return false end end
  end
  local spent=0
  for _,n in pairs(counts) do spent=spent+n end
  local want,left={},spent
  for _,t in ipairs(plan) do
    local n=math.min(left,(t.to or t.from or 0)-(t.from or 0)+1)
    if n<=0 then break end
    local k=(t.name or ""):lower()
    want[k]=(want[k] or 0)+n; left=left-n
  end
  local same=0
  for k,n in pairs(want) do same=same+math.min(n,type(ranks[k])=="number" and ranks[k] or 0) end
  return spent>0 and same/spent>=0.6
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
-- Weapon policy numbers a custom profile may carry (the editor copies the build's own).
local WEAPON_LIST={"melee","ranged","speed","wand","off","share","ref","dagger","daggerSpeed","twoHand","swing"}
local WEAPON_KEYS={}; for _,k in ipairs(WEAPON_LIST) do WEAPON_KEYS[k]=true end
local function normalize(p)
  if type(p)~="table" or p.class~=class() or type(p.weights)~="table" then return nil,"Invalid class or weights" end
  local out={key="custom",class=p.class,label=tostring(p.label or "Custom"):gsub("[^%w _]",""):sub(1,32),
    role=p.role or "Custom",weights={},weapon={},custom=true,version=1}
  for k,v in pairs(p.weights) do if not allowed[k] or not validNumber(v) then return nil,"Invalid stat weight" end; out.weights[k]=v end
  for k,v in pairs(p.weapon or {}) do
    if k=="feral" then
      -- An older Codex left a form's weapon out; Forever counts it.
      if type(v)~="boolean" then return nil,"Invalid weapon policy" end
      if v and (p.weapon.melee or 0)==0 then out.weapon.melee=8; out.weapon.swing=out.weapon.swing or 1 end
    elseif not WEAPON_KEYS[k] or not validNumber(v) then return nil,"Invalid weapon policy"
    elseif not (k=="melee" and v==0 and p.weapon.feral==true) then out.weapon[k]=v end
  end
  out.weapon.off=out.weapon.off or 0.4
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
  local function planOf(p) return p.plan or (p.key=="guide" and LevelingCodexData and LevelingCodexData[ctx.class] and LevelingCodexData[ctx.class].plan) end
  if not key and ctx.class==class() then
    local live,counts=L.liveTree(ctx.class)
    if live and path and follows(path,planOf(path),ns.traitRanks(),counts,paths,live) then source="talents"
    elseif live and treeOf(path and path.spec)~=live then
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
  local plan=planOf(path)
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
  local weights,spec,weapon,hitTalent=L.specWeights(ctx.class,path.spec,rankOf,lvl)
  if not weights then weights=copy(ROLES[role]) end
  if not spec then
    weapon={melee=(role=="Melee damage" or role=="Tank") and 4 or 0,off=0.4,
      ranged=role=="Ranged damage" and 6 or 0,
      wand=role=="Caster damage" and 1 or role=="Healer" and 0.5 or 0}
    local school=({Fire="Fire",Frost="Frost",Shadow="Shadow",Balance="Nature",Elemental="Nature",Arcane="Arcane"})[path.spec]
    if school then weights["sp"..school]=weights.sp or 0 end
  end
  return {key=path.key,class=ctx.class,label=path.spec or "Leveling",role=role,weights=weights,weapon=weapon,hitTalent=hitTalent,version=ns.talentVersion or 0,source=source,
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
  for _,k in ipairs(WEAPON_LIST) do if p.weapon[k] then fields[#fields+1]="w_"..k.."="..p.weapon[k] end end
  -- A tank keeps the shield rule; other roles change nothing.
  if p.role=="Tank" then fields[#fields+1]="tank=1" end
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
        if k=="tank" then p.role=n==1 and "Tank" or nil
        elseif k:sub(1,2)=="w_" then p.weapon[k:sub(3)]=n else p.weights[k]=n end
      end
    end
  end
  return L.setProfile(p)
end
L.profileStatKeys=allowed
