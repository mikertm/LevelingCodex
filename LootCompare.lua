-- One advisory comparison for every surface. Missing facts never become zero stats.
local _, ns = ...
local L = ns.loot
local SLOT = {
  INVTYPE_HEAD={1}, INVTYPE_NECK={2}, INVTYPE_SHOULDER={3}, INVTYPE_CHEST={5}, INVTYPE_ROBE={5},
  INVTYPE_WAIST={6}, INVTYPE_LEGS={7}, INVTYPE_FEET={8}, INVTYPE_WRIST={9}, INVTYPE_HAND={10},
  INVTYPE_FINGER={11,12}, INVTYPE_TRINKET={13,14}, INVTYPE_CLOAK={15}, INVTYPE_WEAPON={16,17},
  INVTYPE_WEAPONMAINHAND={16}, INVTYPE_WEAPONOFFHAND={17}, INVTYPE_2HWEAPON={16},
  INVTYPE_SHIELD={17}, INVTYPE_HOLDABLE={17}, INVTYPE_RANGED={18}, INVTYPE_RANGEDRIGHT={18},
  INVTYPE_THROWN={18}, INVTYPE_RELIC={18},
}
L.slotsFor = function(slot) return SLOT[slot] or {} end
local CLASS = {WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,SHAMAN=7,MAGE=8,WARLOCK=9,DRUID=11}
-- What a class can wear or learn, for when the client's skill list can't be read (and to tell
-- an untrained weapon from one the class can never use). Classic rules (plate and
-- mail at 40) with Forever's additions: rogues use one-handed axes, druids polearms.
local CLASS_ARMOR = {WARRIOR={3,4},PALADIN={3,4},HUNTER={2,3},SHAMAN={2,3},ROGUE={2,2},DRUID={2,2},
  PRIEST={1,1},MAGE={1,1},WARLOCK={1,1}}
local function weaponSet(list) local t={}; for _,n in ipairs(list) do t[n]=true end; return t end
local CLASS_WEAPONS = {
  WARRIOR=weaponSet{0,1,2,3,4,5,6,7,8,10,13,15,16,18}, PALADIN=weaponSet{0,1,4,5,6,7,8},
  HUNTER=weaponSet{0,1,2,3,6,7,8,10,13,15,16,18}, ROGUE=weaponSet{0,2,3,4,7,13,15,16,18},
  PRIEST=weaponSet{4,10,15,19}, SHAMAN=weaponSet{0,1,4,5,10,13,15}, MAGE=weaponSet{7,10,15,19},
  WARLOCK=weaponSet{7,10,15,19}, DRUID=weaponSet{4,5,6,10,13,15},
}
local CLASS_SHIELD = {WARRIOR=true,PALADIN=true,SHAMAN=true}
-- Relics: librams, idols and totems (armor subclasses 7-9), one class each.
local RELIC_CLASS = {[7]="PALADIN",[8]="DRUID",[9]="SHAMAN"}
local RELIC_NAMES = {[7]="librams",[8]="idols",[9]="totems"}
local CLASS_DUAL = {WARRIOR=20,HUNTER=20,ROGUE=10}
L.WEAPON_NAMES = {[0]="One-Handed Axes",[1]="Two-Handed Axes",[2]="Bows",[3]="Guns",[4]="One-Handed Maces",
  [5]="Two-Handed Maces",[6]="Polearms",[7]="One-Handed Swords",[8]="Two-Handed Swords",[10]="Staves",
  [13]="Fist Weapons",[15]="Daggers",[16]="Thrown",[18]="Crossbows",[19]="Wands",[14]="Miscellaneous weapons",[20]="Fishing Poles"}
function L.classArmor(class, level)
  local a=CLASS_ARMOR[class]; if not a then return end
  return (level or 1)>=40 and a[2] or a[1]
end
-- Miscellaneous weapons (a Mining Pick, a Blacksmith Hammer) and fishing poles need no weapon
-- skill: every class can equip them. Obsolete (9) and spears (17) aren't known either way.
local ANY_CLASS = {[14]=true,[20]=true}
local UNKNOWN_SUB = {[9]=true,[17]=true}
function L.classWeapon(class, sub)
  if ANY_CLASS[sub] then return true end
  if UNKNOWN_SUB[sub] then return nil end
  local w=CLASS_WEAPONS[class]; if w then return w[sub]==true end
end
local function has(list, x)
  for _, v in ipairs(list or {}) do if v == x then return true end end
  return false
end
local function maskHas(mask, n) return math.floor(mask / 2^(n-1)) % 2 == 1 end
local function result(verdict, reason, item)
  return {verdict=verdict,reason=reason,candidate=item,warnings={},replacedSlots={},baseline={},statDelta={}}
end

-- The two sides of a battleground share their gear; the client names one side's faction.
local SISTER = {["Silverwing Sentinels"]="Warsong Outriders",["Stormpike Guard"]="Frostwolf Clan",
  ["Warsong Outriders"]="Silverwing Sentinels",["Frostwolf Clan"]="Stormpike Guard"}
local HORDE = {["Silverwing Sentinels"]=false,["Stormpike Guard"]=false,["Warsong Outriders"]=true,["Frostwolf Clan"]=true}
function L.standingWith(ctx, faction)
  local r = ctx.reputation
  return r and math.max(r[faction] or 0, SISTER[faction] and r[SISTER[faction]] or 0)
end
L.STANDINGS = {"Hated","Hostile","Unfriendly","Neutral","Friendly","Honored","Revered","Exalted"}
-- state "yes", "no" or "unknown"; an "unknown" with notes can still be scored as an estimate.
-- skipLevel scores an item you can't wear yet as if you were its level (proficiency too).
function L.eligible(item, ctx, proposed, insertedSlot, skipLevel)
  local r, p = item.restrictions or {}, ctx.proficiencies
  local level = ctx.level or 1
  if (item.requiredLevel or 0) > level then
    if not skipLevel then return {state="no",reasons={"Requires level "..item.requiredLevel}} end
    level = item.requiredLevel
  end
  if r.classes and not has(r.classes, ctx.class) then return {state="no",reasons={"Restricted to another class"}} end
  if r.classMask and CLASS[ctx.class] and not maskHas(r.classMask, CLASS[ctx.class]) then
    return {state="no",reasons={"Restricted to another class"}}
  end
  if r.races and not has(r.races, ctx.race) then return {state="no",reasons={"Restricted to another race"}} end
  if r.faction and r.faction ~= "All" and r.faction ~= ctx.faction then return {state="no",reasons={"Wrong faction"}} end
  local unknown = {}
  if not (item.complete and item.complete.restrictions) then unknown[#unknown+1]="Check the item's requirements" end
  if r.text and not (r.skill and ctx.professions or r.reputation and ctx.reputation) then unknown[#unknown+1]=r.text end
  if r.skill then
    if not ctx.professions then unknown[#unknown+1]="Needs a profession skill"
    elseif (ctx.professions[r.skill] or 0) < (r.skillRank or 1) then return {state="no",reasons={"Profession skill is too low"}} end
  end
  if r.reputation then
    if not ctx.reputation then
      if not r.text then unknown[#unknown+1]="Needs reputation" end
    elseif L.standingWith(ctx, r.reputation) < (r.standing or 0) then
      local side = HORDE[r.reputation] ~= nil and HORDE[r.reputation] ~= (ctx.faction == "Horde") and SISTER[r.reputation] or r.reputation
      return {state="no",reasons={"Reach "..(L.STANDINGS[r.standing] or "a higher standing").." with "..side.." first"}}
    end
  end
  if item.classID == 4 and (item.subclassID or 0) >= 1 and item.subclassID <= 4 then
    local wear = L.classArmor(ctx.class, level)
    local known = p and p.armorKnown ~= false and p.armor or nil
    local names = {"Cloth","Leather","Mail","Plate Mail"}
    if wear and item.subclassID > wear then return {state="no",reasons={"Armor proficiency required"}}
    elseif known and item.subclassID > known then
      if not wear then return {state="no",reasons={"Armor proficiency required"}} end
      if not skipLevel then unknown[#unknown+1]="Train "..names[item.subclassID].." at your class trainer first" end
    elseif not known and not wear then unknown[#unknown+1]="Armor proficiency not known" end
  end
  if item.slot == "INVTYPE_RELIC" and RELIC_CLASS[item.subclassID] and CLASS[ctx.class] and RELIC_CLASS[item.subclassID] ~= ctx.class then
    return {state="no",reasons={"Your class can't use "..RELIC_NAMES[item.subclassID]}}
  end
  if item.classID == 2 and item.subclassID ~= nil then
    local can = L.classWeapon(ctx.class, item.subclassID)
    local trained = ANY_CLASS[item.subclassID] or p and p.weapons and p.weapons[item.subclassID]
    if not trained then
      if can == false then return {state="no",reasons={"Your class can't use "..(L.WEAPON_NAMES[item.subclassID] or "this weapon")}} end
      if can then
        if p and p.weaponKnown then unknown[#unknown+1]="Train "..(L.WEAPON_NAMES[item.subclassID] or "this weapon").." at a weapon master first"
        elseif not skipLevel then unknown[#unknown+1]="Check you have trained "..(L.WEAPON_NAMES[item.subclassID] or "this weapon") end
      else unknown[#unknown+1]="Weapon proficiency not known" end
    end
  end
  if item.slot == "INVTYPE_SHIELD" then
    local shield = p and p.shield
    if shield == nil and CLASS_ARMOR[ctx.class] then shield = CLASS_SHIELD[ctx.class] == true end
    if shield == false then return {state="no",reasons={"Shield proficiency required"}} end
    if shield == nil then unknown[#unknown+1]="Shield proficiency not known" end
  end
  if proposed[17] == item and item.classID == 2 and item.slot ~= "INVTYPE_2HWEAPON" then
    local dual = p and p.dualWield
    if not dual and CLASS_ARMOR[ctx.class] then dual = CLASS_DUAL[ctx.class] ~= nil and level >= CLASS_DUAL[ctx.class] end
    if dual == false then return {state="no",reasons={"Dual wield required"}} end
    if dual == nil then unknown[#unknown+1]="Dual wield not known" end
  end
  if r.unique then
    for slot, other in pairs(proposed) do
      if slot~=insertedSlot and other and other.restrictions and other.restrictions.unique == r.unique then
        return {state="no",reasons={"Conflicts with an equipped unique item"}}
      end
    end
  end
  if #unknown > 0 then return {state="unknown",reasons=unknown} end
  return {state="yes",reasons={}}
end

-- A short reason for each effect line the score leaves out.
local function effectNote(line)
  if line:find("^Use:") then return "Use effect not counted" end
  if line:find("^Chance on hit:") then return "Chance on hit not counted" end
  if line:find("Set:") or line:find("^%(") then return "Set bonus not counted" end
  return "Equip effect not counted"
end
local function addNote(notes, text)
  for _, n in ipairs(notes) do if n == text then return end end
  notes[#notes+1] = text
end
L.addNote = addNote

-- Effects with a plain average: "Use: Increases Strength by 60 for 20 sec. (2 Min Cooldown)" is
-- worth its share of the time; "Chance on hit" damage and buffs their rate; "Adds 3 damage to your
-- melee attacks" once a swing. Everything else stays uncounted.
-- PROC_RATE[item] = procs a minute measured on Forever (players' combat logs, github.com/wowsims/forever
-- issue 964, read 2026-12-23; a few carried over from Classic); 1.9 = the middle of them, for the rest.
local PROC_DEFAULT, PROC_SHARE, SWING = 1.9, 0.7, 2.6
local PROC_RATE = {
  [647]=1.2,[754]=1,[809]=1.05,[810]=4.55,[811]=1.7,[869]=2.8,[870]=0.95,[937]=0.9,[1263]=1,[1265]=0.95,
  [1318]=1.9,[1481]=2.15,[1482]=1.5,[1726]=0.85,[1727]=1.1,[1982]=2,[2163]=1.05,[2164]=1.55,[2205]=2.1,
  [2256]=1.05,[2291]=1,[2299]=1.05,[2912]=1,[2915]=0.9,[2942]=2.4,[3194]=2.05,[3854]=4.9,[4446]=4.35,
  [5756]=2.25,[6220]=1.55,[6472]=1.75,[6681]=3.75,[6831]=2,[6904]=1.45,[6909]=2.25,[7710]=2.55,[7730]=2.25,
  [7736]=0.55,[7753]=0.95,[7959]=1,[8006]=3.6,[8190]=1.2,[8225]=2.15,[8708]=2,[9372]=1.5,[9386]=1.7,
  [9418]=1.95,[9425]=1.05,[9446]=4.25,[9453]=1.8,[9475]=2.2,[9477]=1,[9478]=2,[9486]=1.95,[9511]=2.1,
  [9639]=2,[9651]=1.95,[10626]=2.3,[10627]=3.05,[10628]=1.45,[10761]=2.85,[10772]=2.4,[10797]=2.1,
  [10803]=1.95,[10804]=3.5,[10805]=1.65,[10847]=4.5,[11121]=3.3,[11744]=3.2,[11803]=2,[11809]=5.3,
  [11816]=2.05,[11817]=2.1,[11902]=1.95,[12463]=1.5,[12531]=3.3,[12582]=1.7,[12583]=0.95,[12621]=3.7,
  [12777]=1,[12790]=1,[12791]=2.05,[12794]=0.5,[12795]=1,[12969]=0.9,[12974]=0.6,[12992]=2.4,[13016]=1,
  [13032]=1,[13035]=1.1,[13053]=0.75,[13054]=1.1,[13057]=1.1,[13060]=3,[13183]=1.7,[13246]=1,[13285]=2.05,
  [13286]=1.6,[13348]=1.1,[13361]=1.95,[13393]=1.55,[13399]=2.35,[13401]=2.1,[13952]=1.9,[13983]=1.9,
  [13984]=2.2,[14487]=1.8,[14531]=3.25,[15814]=1.1,[17182]=0.7,[17193]=1,[17223]=1.5,[17730]=1.2,
  [17738]=2.45,[17752]=2.1,[17766]=1.8,[18498]=2.15,[19019]=6,[19099]=1.4,[19100]=1.4,[19324]=0.4,
  [274963]=1.45,[289294]=6,[289295]=0.7,
}
L.PROC_RATE = PROC_RATE
local USE_STATS = {
  {"increases? your strength by (%d+)","str"},{"increases? strength by (%d+)","str"},
  {"increases? your agility by (%d+)","agi"},{"increases? agility by (%d+)","agi"},
  {"increases? your attack power by (%d+)","ap"},{"increases? attack power by (%d+)","ap"},
  {"increases? your armor by (%d+)","armor"},{"increases? armor by (%d+)","armor"},
  {"spell damage and healing by up to (%d+)","sp"},
  {"damage and healing done by magical spells and effects by up to (%d+)","sp"},
}
local function buffOf(body)
  for _, u in ipairs(USE_STATS) do
    local n = body:match(u[1])
    if n then return u[2], tonumber(n) end
  end
end
-- All the damage one proc does: a hit, a bleed's total ("70 damage over 7 sec"), ticks ("13 damage
-- every 2 sec ... for 14 sec"), stolen life; several parts add up. nil = none it can read.
local SCHOOL = {fire=true,frost=true,shadow=true,nature=true,arcane=true,holy=true,holyfire=true,physical=true}
local function procDamage(low, rate)
  if low:find("heals? ") or low:find("absorb") or low:find("weapon damage") then return end
  local total, at = 0, 1
  local lasts = tonumber(low:match("for (%d+%.?%d*) sec") or low:match("lasts for (%d+%.?%d*) sec") or "")
  while true do
    local s, e, n, word = low:find("(%d+) (%a+)", at)
    if not s then break end
    local tail = low:sub(e+1)
    local hit
    if word == "damage" or word == "life" then hit = true
    elseif SCHOOL[word] and tail:find("^ damage") then hit = true; tail = tail:sub(8)
    elseif SCHOOL[word] and tail:find("^ and %d+ %a+ damage") then hit = true end
    if hit then
      n = tonumber(n)
      local from = low:sub(1, s-1):match("(%d+) to $")
      if from then n = (n+tonumber(from))/2 end
      local every = tonumber(tail:match("^ every (%d+) sec") or "")
      local over = tonumber(tail:match("^ over (%d+) sec") or "")
      if every and lasts then n = n*lasts/every; over = lasts elseif every then n = 0 end
      -- A bleed renewed before it ends doesn't stack.
      if over and rate*over > 60 then n = n*60/(rate*over) end
      total = total+n
    end
    at = e+1
  end
  return total > 0 and total or nil
end
-- Parsed once per item (keyed by its lines) into { stats = { stat = n }, procDps, extra (extra
-- swings a second), swing (damage a swing) } and the lines left over. The catalog's line and the client's own may both be there: the
-- same effect counts once (the larger).
local parsed = setmetatable({}, {__mode="k"})
local function effectParts(lines, id)
  local hit = parsed[lines]
  if hit then return hit end
  local rate = PROC_RATE[id or 0] or PROC_DEFAULT
  local out = {stats={},left={}}
  local function add(stat, n) out.stats[stat] = math.max(out.stats[stat] or 0, n) end
  for _, line in ipairs(lines) do
    local low, used = line:lower(), false
    if low:find("^use:") then
      local cd = low:match("%((%d+) min") ; cd = cd and tonumber(cd)*60
      local body = low:gsub("%b()", "")
      local lasts = body:match("for (%d+%.?%d*) sec"); lasts = tonumber(lasts)
      if not lasts then lasts = tonumber(body:match("for (%d+%.?%d*) min") or ""); lasts = lasts and lasts*60 end
      if cd and lasts and not body:find("reduc") and not body:find("lower") then
        local stat, n = buffOf(body)
        if stat then add(stat, n*math.min(1,lasts/cd)); used = true end
      end
    elseif low:find("^chance on hit:") then
      local n = procDamage(low, rate)
      if n then out.procDps = math.max(out.procDps or 0, n*rate/60); used = true
      elseif low:find("grants an extra attack") then out.extra = rate/60; used = true
      end
      if not low:find("reduc") and not low:find("lower") then
        local lasts = tonumber(low:match("for (%d+) sec") or "")
        local stat, up = buffOf(low)
        if stat and lasts then add(stat, up*(1-math.exp(-rate*lasts/60))); used = true end
      end
    elseif low:find("^equip: adds %d+ %a+ damage to your") then
      out.swing = math.max(out.swing or 0, tonumber(low:match("adds (%d+)"))); used = true
    end
    local haste = low:match("^equip: increases your attack speed and casting speed by (%d+%.?%d*)%%")
    if haste then out.haste = (out.haste or 0)+tonumber(haste)
    elseif used then out.any = true else out.left[#out.left+1] = line end
  end
  parsed[lines] = out
  return out
end
L.effectParts = effectParts

-- A weapon's DPS weight in the hand it goes in: an off-hand hits for half and misses more, a slow
-- weapon strikes harder with abilities, some builds need daggers.
local function weaponValue(item, w, hand)
  -- Nobody fights with a fishing pole: its damage is no reason to wear it.
  if item.subclassID == 20 then return 0 end
  if item.classID == 2 and item.subclassID == 19 then return math.max(w.wand or 0, w.ranged or 0) end
  local ranged = item.slot == "INVTYPE_RANGED" or item.slot == "INVTYPE_RANGEDRIGHT" or item.slot == "INVTYPE_THROWN"
  local n = ranged and (w.ranged or 0) or (w.melee or 0)
  if n == 0 then return 0 end
  local off = hand == 17 or item.slot == "INVTYPE_WEAPONOFFHAND"
  local rangedBuild = (w.ranged or 0) > 0
  if off then n = n*(w.off or 1) end
  if ranged == rangedBuild then
    if not off and w.share and w.ref and type(item.speed) == "number" and item.speed > 0 then
      local speed = item.speed*(item.subclassID == 15 and w.daggerSpeed or 1)
      n = n*(1-w.share+w.share*speed/w.ref)
    end
    if w.dagger and item.classID == 2 and item.subclassID ~= 15 then n = n*w.dagger end
    if w.twoHand and item.slot == "INVTYPE_2HWEAPON" then n = n*w.twoHand end
  end
  return n
end

-- What one of an item's stats adds to its score.
function L.statScore(item, key, weights)
  local stats = item.stats or {}
  local n = stats[key] or 0
  -- The client may list one Crit or Hit twice, as melee and as spells: it counts once.
  if key == "spellCrit" and stats.crit or key == "spellHit" and stats.hit then return 0 end
  local value = n * (weights[key] or 0)
  -- An older "damage and healing done by magical spells" line is healing too; Forever's own
  -- healing gear lists healing on its own (Data: heal), so only spell power without it counts.
  if key == "sp" and not stats.heal and not item.spDamageOnly then value = value + n * (weights.heal or 0) end
  -- Forever: bonus healing also gives a third as much spell damage.
  if key == "heal" and not stats.sp then value = value + n / 3 * (weights.sp or 0) end
  return value
end
-- hand: the slot it goes in (17 = an off-hand weapon). value plus: complete = the stats are known well enough to compare; notes = what the
-- score leaves out (effects, set bonuses, enchants, an unrolled random bonus).
function L.score(item, profile, hand)
  if item == false then return {value=0,complete=true,warnings={},notes={}} end
  if not item then return {complete=false,warnings={"Item stats are not fully known"},notes={}} end
  if not profile then return {complete=false,warnings={"Select a loot profile"},notes={}} end
  local value, warnings, notes = 0, {}, {}
  if not item.complete or not item.complete.stats then
    if item.random then addNote(notes, "Random bonus not counted (\"of the ...\")")
    else return {complete=false,warnings={"Item stats are not fully known"},notes=notes} end
  end
  local weights = profile.weights or {}
  for key in pairs(item.stats or {}) do value = value + L.statScore(item, key, weights) end
  local w = profile.weapon or {}
  local weaponWeight = item.classID == 2 and weaponValue(item, w, hand) or 0
  if item.classID==2 then
    if weaponWeight>0 and type(item.damage)~="number" then warnings[#warnings+1]="Weapon damage is not fully known" end
    if (w.speed or 0)>0 and type(item.speed)~="number" then warnings[#warnings+1]="Weapon speed is not fully known" end
  end
  if item.damage then value = value + item.damage * weaponWeight end
  local bonus = (item.stats or {}).weaponDmg
  if bonus and type(item.speed)=="number" and item.speed>0 then value = value + bonus / item.speed * weaponWeight end
  if item.speed and w.speed then value = value + item.speed * w.speed end
  if item.warnings and #item.warnings > 0 then
    local fx = effectParts(item.warnings, item.id)
    -- A plain stat the client keeps in the item's text: counted whole, and no estimate.
    if fx.haste then value = value + fx.haste * (weights.haste or 0) end
    if fx.any then
      for key, n in pairs(fx.stats) do value = value + n * (weights[key] or 0) end
      if fx.stats.sp then value = value + fx.stats.sp * (weights.heal or 0) end
      -- A proc is damage of its own: an off-hand's isn't halved, but your abilities don't strike
      -- with it the way they do with weapon DPS (PROC_SHARE).
      if fx.procDps and weaponWeight > 0 then
        local shot = item.slot == "INVTYPE_RANGED" or item.slot == "INVTYPE_RANGEDRIGHT" or item.slot == "INVTYPE_THROWN"
        value = value + PROC_SHARE * fx.procDps * (shot and (w.ranged or 0) or (w.melee or 0))
      end
      if fx.extra and item.damage and item.speed then
        value = value + PROC_SHARE * fx.extra * item.speed * item.damage * weaponWeight
      end
      value = value + PROC_SHARE * (fx.swing or 0) / (w.swing or SWING) * (w.melee or 0)
      addNote(notes, "Effect averaged over time")
    end
    for _, line in ipairs(fx.left) do addNote(notes, effectNote(line)) end
  end
  if item.complete and not item.complete.effects and #notes == 0 then addNote(notes, "Some effects not counted") end
  if item.restrictions and item.restrictions.set then addNote(notes, "Set bonus not counted") end
  for _, line in ipairs(item.notes or {}) do addNote(notes, line) end
  return {value=value,complete=#warnings==0,warnings=warnings,notes=notes}
end

-- Why an item scores nothing: its effects only, resistances only, no stats listed, or stats
-- this build doesn't use (a caster looking at a strength belt).
local RESISTS = {resHoly=true,resFire=true,resNature=true,resFrost=true,resShadow=true,resArcane=true}
function L.noValueReason(item, score)
  local effects = {}
  for _, n in ipairs(score and score.notes or {}) do
    local what = n:match("^(.-) not counted$")
    if what and not n:find("^Random") and not n:find("^Enchant") then effects[#effects+1] = what:lower() end
  end
  local any, resist = false, false
  for key, n in pairs(item.stats or {}) do
    if n ~= 0 and key ~= "armor" then any = true; if RESISTS[key] then resist = true end end
  end
  if #effects > 0 and not any then return "Only its "..table.concat(effects, ", ")..": not scored" end
  if resist then
    local other = false
    for key, n in pairs(item.stats or {}) do if n ~= 0 and key ~= "armor" and not RESISTS[key] then other = true end end
    if not other then return "Resistances only: not part of the score" end
  end
  if not any and item.random then return "Its random bonus (\"of the ...\") sets its stats" end
  if not any and item.classID ~= 2 and (item.stats or {}).armor == nil then return "No stats listed: read the tooltip" end
  return "No stats your build uses"
end

-- A shield or held off-hand stays: a one-hander is only weighed for the main hand then, and
-- for a tank path too (Michael's Protection warrior was offered a mace for his shield's hand).
function L.keepsOffHand(ctx, slots)
  local off = slots and slots[17]
  if off and (off.slot=="INVTYPE_SHIELD" or off.slot=="INVTYPE_HOLDABLE") then return true end
  local profile = ctx and ctx.profile
  if profile and profile.role=="Tank" and CLASS_SHIELD[ctx.class] then return true end
  return false
end

function L.compare(ref, ctx, baseline, weaponSlot)
  ctx = ctx or (L.context and L.context())
  local item = type(ref) == "table" and ref or (L.item and L.item(ref))
  if not item then return result("needsReview","Item information is unavailable") end
  if item.state == "loading" then return result("loading","Loading item information",item) end
  if not ctx then return result("needsReview","Character information is unavailable",item) end
  if not baseline and ctx.snapshot and ctx.snapshot.equipmentKnown==false then
    return result("needsReview","Equipped gear is not currently readable; the previous snapshot may be stale",item)
  end
  local slots = baseline or (ctx.snapshot and ctx.snapshot.slots) or {}
  local locations = L.slotsFor(item.slot)
  if item.slot=="INVTYPE_WEAPON" and (weaponSlot==16 or weaponSlot==17) then locations={weaponSlot}
  elseif item.slot=="INVTYPE_WEAPON" and L.keepsOffHand(ctx, slots) then locations={16} end
  if #locations == 0 then return result(item.slot and "cannotEquip" or "needsReview",item.slot and "This is not a supported equipment slot" or "Equipment slot information is unavailable",item) end
  local r = L.compareSlots(item, ctx, slots, locations)
  if r.verdict == "cannotEquip" and (item.requiredLevel or 0) > (ctx.level or 1) and r.reason == "Requires level "..item.requiredLevel then
    -- Rate it for the level you can wear it: the same gear, the same profile.
    local f = L.compareSlots(item, ctx, slots, locations, true)
    if f.verdict == "cannotEquip" then r.reason = f.reason end
    if f.confidence == "complete" then
      r.future = {level=item.requiredLevel,verdict=f.verdict,percent=f.percent,delta=f.delta,estimate=f.estimate,noValue=f.noValue,reason=f.reason,
        notes=f.notes,eligibleWhy=f.eligibleWhy,score=f.score,baselineScore=f.baselineScore}
      r.score, r.baselineScore, r.statDelta, r.baseline, r.replacedSlots = f.score, f.baselineScore, f.statDelta, f.baseline, f.replacedSlots
    end
  end
  return r
end

-- The whole equipped set's score: a change is shown as a share of it, so a shield replacing a
-- weak one reads "+3%" of your gear, not "+250%" of that one slot.
local function gearTotal(slots, profile)
  local total = 0
  for _, n in ipairs(L.slotOrder or {}) do
    local it = slots[n]
    if it then local s = L.score(it, profile, n); total = total + (s.value or 0) end
  end
  return total
end
L.gearTotal = gearTotal

-- The best thing in your bags for the other hand: going from a two-hander to a one-hander (or
-- back) is a change of both hands, not of one. hand 17 = an off-hand, 16 = a one-hand weapon.
local function bagPartner(ctx, hand, item)
  local bags = ctx.snapshot and ctx.snapshot.bagLinks
  if not bags or not next(bags) or not L.item or not ctx.profile then return end
  ctx.partners = ctx.partners or {}
  local list = ctx.partners[hand]
  if not list then
    list = {}
    local tank = ctx.profile.role == "Tank" and CLASS_SHIELD[ctx.class]
    for key, n in pairs(bags) do
      local it = n > 0 and L.item(key)
      local kind = it and it.state ~= "loading" and it.slot
      local fits
      if hand == 17 then fits = kind == "INVTYPE_SHIELD" or kind == "INVTYPE_HOLDABLE" or
        not tank and (kind == "INVTYPE_WEAPON" or kind == "INVTYPE_WEAPONOFFHAND")
      else fits = kind == "INVTYPE_WEAPON" or kind == "INVTYPE_WEAPONMAINHAND" end
      if fits and not ANY_CLASS[it.classID == 2 and it.subclassID or 0] then
        if L.eligible(it, ctx, {[hand]=it}, hand).state ~= "no" then
          local s = L.score(it, ctx.profile, hand)
          if s.complete and s.value > 0 then list[#list+1] = {item=it,value=s.value,n=n} end
        end
      end
    end
    table.sort(list, function(a,b) if a.value ~= b.value then return a.value > b.value end return a.item.id < b.item.id end)
    ctx.partners[hand] = list
  end
  for _, p in ipairs(list) do
    if p.item.key ~= item.key or p.n > 1 then return p end
  end
end
L.bagPartner = bagPartner

-- Hit past the cap does nothing (the white swings of two weapons still gain some): 8% against raid
-- bosses, 17% with spells, about 6% against the mobs you level on. Talents fill part of it. Returns
-- what this change adds to (or, below 0, takes off) the hit you waste, in score.
local function wastedHit(slots, ctx, proposed)
  local profile = ctx.profile or {}
  local w = profile.weights
  if not w or (w.hit or 0) == 0 then return 0 end
  local caster = (w.sp or 0) >= 1 and (w.ap or 0) == 0 or (w.heal or 0) >= 1
  local cap = ((ctx.level or 1) < 60 and 6 or caster and 17 or 8)-(profile.hitTalent or 0)
  cap = math.max(0, cap)
  -- The client may list the one Hit twice, as melee and as spells.
  local function hitOf(it) local st = it and it.stats; return st and math.max(st.hit or 0, st.spellHit or 0) or 0 end
  -- What a set of gear wastes: two weapons' white swings still gain from hit past the cap.
  local function waste(set)
    local hit = 0
    for _, n in ipairs(L.slotOrder or {}) do hit = hit+hitOf(set[n]) end
    local off = set[17]
    local dual = (w.rap or 0) == 0 and off and off.classID == 2 and off.slot ~= "INVTYPE_2HWEAPON" and set[16]
    return math.max(0, hit-cap)*w.hit*(dual and 0.6 or 1)
  end
  return waste(proposed)-waste(slots)
end

function L.compareSlots(item, ctx, slots, locations, skipLevel)
  local best, uncertain, refusal
  local total
  local twoHander = slots[16] and slots[16].slot == "INVTYPE_2HWEAPON"
  for _, slot in ipairs(locations) do
    local proposed, replaced = {}, {slot}
    for k,v in pairs(slots) do proposed[k]=v end
    proposed[slot] = item
    if item.slot == "INVTYPE_2HWEAPON" then proposed[17]=false; replaced={16,17} end
    -- A one-hander in the main hand replaces a two-hander; the off hand is then empty.
    local swapTwoHand = twoHander and item.slot ~= "INVTYPE_2HWEAPON" and slot == 16
    if swapTwoHand then proposed[17]=false; replaced={16,17} end
    local partnerMissing = twoHander and item.slot ~= "INVTYPE_2HWEAPON" and slot == 17
    local partner, oldPartner
    if swapTwoHand then
      partner = bagPartner(ctx, 17, item)
      if partner then proposed[17]=partner.item end
    elseif partnerMissing then
      partner = bagPartner(ctx, 16, item)
      if partner then partnerMissing=false; replaced={17,16}; proposed[16]=partner.item end
    elseif item.slot == "INVTYPE_2HWEAPON" and not twoHander and slots[16] and slots[17] == false then
      oldPartner = bagPartner(ctx, 17, item)
    end
    local eligible = L.eligible(item,ctx,proposed,slot,skipLevel)
    if eligible.state == "no" then
      refusal = refusal or result("cannotEquip",eligible.reasons[1],item)
    else
      local r = result("needsReview",eligible.reasons[1] or "Comparison needs more information",item)
      r.eligibility=eligible.state; r.eligibleWhy=eligible.reasons; r.replacedSlots=replaced; r.notes={}
      local weapon=slots[slot]
      if weapon and weapon.classID==2 and item.classID==2 and type(weapon.damage)=="number" and type(item.damage)=="number" then
        r.weaponDpsDelta=item.damage-weapon.damage
      end
      local score = L.score(item,ctx.profile,slot)
      if partner then
        score.value = score.value and score.value+partner.value
        for key,value in pairs(partner.item.stats or {}) do r.statDelta[key]=(r.statDelta[key] or 0)+value end
        L.addNote(r.notes, "Counted with "..(partner.item.name or "the other hand").." from your bags")
      end
      local old, complete = 0, score.complete and not partnerMissing
      r.warnings=score.warnings
      for _, line in ipairs(score.notes or {}) do L.addNote(r.notes, line) end
      if eligible.state == "unknown" then for _, line in ipairs(eligible.reasons) do L.addNote(r.notes, line) end end
      if partnerMissing then r.warnings[#r.warnings+1]="Pair it with a one-hand weapon in place of your two-hander" end
      if oldPartner then
        old = old+oldPartner.value
        L.addNote(r.notes, "Against your one-hander with "..(oldPartner.item.name or "an off-hand").." from your bags")
      end
      if swapTwoHand and not partner then L.addNote(r.notes, item.slot=="INVTYPE_WEAPON" and "Compared with your two-hander; an off-hand adds to it" or "Compared with your two-hander") end
      local effectOnly
      for _, n in ipairs(replaced) do
        local before=slots[n]
        -- An off-hand is confirmed empty when an equipped two-hander occupies both hands.
        if n==17 and twoHander then before=false end
        local s=L.score(before,ctx.profile,n)
        if before and s.value==0 then
          for _, line in ipairs(s.notes or {}) do
            if line:find("effect not counted$") or line=="Chance on hit not counted" then effectOnly=before end
          end
        end
        if not s.value then complete=false else old=old+s.value end
        if not s.complete then complete=false end
        for _, line in ipairs(s.warnings) do r.warnings[#r.warnings+1]=line end
        for _, line in ipairs(before and s.notes or {}) do
          L.addNote(r.notes, line == "Enchant not counted" and "You'd lose the enchant on "..(before.name or "your item")
            or "Equipped item's effects not counted")
        end
        if before then r.baseline[#r.baseline+1]=before end
        for key,value in pairs(before and before.stats or {}) do r.statDelta[key]=(r.statDelta[key] or 0)-value end
      end
      for key,value in pairs(item.stats or {}) do r.statDelta[key]=(r.statDelta[key] or 0)+value end
      if score.value then
        local waste=wastedHit(slots, ctx, proposed)
        if waste>0 then score.value=score.value-waste; L.addNote(r.notes,"Hit past the cap left out")
        elseif waste<0 then old=old+waste end
      end
      -- What you wear there is worth its effect, which has no score: no verdict from stats alone.
      if effectOnly and old==0 and score.value and score.value>0 then
        complete=false
        r.warnings[#r.warnings+1]=(effectOnly.name or "Your item").." is worn for its effect: compare them yourself"
      end
      if score.value then r.score=score.value; r.baselineScore=old; r.delta=score.value-old end
      local worn=#r.baseline>0
      if complete and r.delta and old==0 and score.value==0 then
        -- Nothing on it your build values (a caster's look at a strength belt).
        r.verdict="sidegrade"; r.confidence="complete"; r.noValue=true
        r.reason=L.noValueReason(item, score)
        if not best or r.delta>best.delta then best=r end
      elseif complete and r.delta then
        total = total or gearTotal(slots, ctx.profile)
        r.slotPercent=old>0 and r.delta/old*100 or nil
        r.percent=total>0 and r.delta/total*100 or nil
        r.verdict=r.delta>old*0.01 and "upgrade" or r.delta < -old*0.01 and "downgrade" or "sidegrade"
        r.reason=old==0 and (worn and "What you wear there has no stats your build uses" or "Fills an empty slot") or "Estimated gear score; review the stat tradeoffs"
        r.confidence="complete"
        -- A tank's abilities and block need the shield: a two-hander never takes its place.
        if item.slot=="INVTYPE_2HWEAPON" and ctx.profile and ctx.profile.role=="Tank" and slots[17] and slots[17].slot=="INVTYPE_SHIELD" then
          r.delta=math.min(r.delta,-old*0.02-0.01); r.verdict="downgrade"
          r.slotPercent=old>0 and r.delta/old*100 or nil; r.percent=total>0 and r.delta/total*100 or nil
          table.insert(r.notes,1,"Your build fights with a shield")
        end
        r.estimate=#r.notes>0 or nil
        if r.estimate then r.reason=r.notes[1] end
        if not best or r.delta>best.delta then best=r end
      else
        r.confidence="provisional"
        if #r.warnings>0 then r.reason=r.warnings[1] end
        if not uncertain or (r.delta or -math.huge)>(uncertain.delta or -math.huge) then uncertain=r end
      end
    end
  end
  -- An empty slot of the pair takes it whatever the other one holds.
  if best and best.replacedSlots[1] and slots[best.replacedSlots[1]]==false and #best.replacedSlots==1 then return best end
  if best and uncertain and not (uncertain.warnings[1] or ""):find("one-hand weapon in place",1,true) then
    best.verdict="needsReview";best.confidence="provisional"
    best.reason="Another eligible replacement slot is not fully known; review both slots"
    return best
  end
  return best or uncertain or refusal or result("needsReview","No legal comparison available",item)
end
