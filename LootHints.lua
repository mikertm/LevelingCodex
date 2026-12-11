-- Read-only tooltip and reward annotations. No selection, rolling, purchases, or equipment writes.
local _, ns = ...
local L=ns.loot
local call=L.call
local SCORE_ICON="|TInterface\\Icons\\inv_chest_plate04:12:12:0:0|t "
local SCORE_COLORS={
  upgrade={0.67,0.90,0.50}, downgrade={1.00,0.62,0.55},
  cannotEquip={1.00,0.62,0.55}, sidegrade={0.88,0.86,0.70},
  future={0.55,0.78,1.00},
}
local function pct(percent,delta)
  return percent and string.format("%+.1f%%",percent) or string.format("%+.1f",delta or 0)
end
-- The notes say what the score leaves out ("Use effect not counted"), shortest first.
function L.notesText(notes)
  local out={}
  for _,n in ipairs(notes or {}) do
    local short=n:match("^(.-) not counted")
    out[#out+1]=short and short:lower() or n
  end
  if #out==0 then return end
  local counted,other={},{}
  for i,n in ipairs(notes) do if n:find(" not counted",1,true) then counted[#counted+1]=out[i] else other[#other+1]=n end end
  local text=#counted>0 and ("skips "..table.concat(counted,", ")) or nil
  if #other>0 then text=(text and text.."; " or "")..table.concat(other,"; ") end
  return text
end
-- One line for the tooltip: the verdict and how much, or what's missing. Returns text, colour key.
local function scoreLine(item,ctx,r)
  if r.noValue then return r.reason or "No stats your build uses",r.verdict end
  if r.confidence=="complete" then
    local label=L.labels[r.verdict] or r.verdict
    local score=(r.estimate and "about " or "")..(r.percent and pct(r.percent).." gear score" or
      (r.baselineScore==0 and "fills an empty slot" or pct(nil,r.delta).." gear score"))
    local rank=L.catalogRank(item,ctx,r)
    return label..": "..score..(rank and string.format(" | Rank #%d",rank) or ""),r.verdict
  end
  if r.verdict=="cannotEquip" then
    local f=r.future
    if f and f.noValue then return string.format("At level %d: %s",f.level,((f.reason or "No stats your build uses"):gsub("^%u",string.lower))),"future" end
    if f then
      local score=f.percent and pct(f.percent) or (f.baselineScore==0 and "fills a slot" or pct(nil,f.delta))
      return string.format("At level %d: %s%s (%s)",f.level,f.estimate and "about " or "",score,(L.labels[f.verdict] or f.verdict):lower()),"future"
    end
    return "Cannot equip"..(r.reason and r.reason~="" and ": "..r.reason or ""),r.verdict
  end
  if r.verdict=="loading" then return "Loading score","loading" end
  if r.reason and r.reason~="" and r.reason~="Comparison needs more information" then return r.reason,"needsReview" end
  return "Score unavailable","needsReview"
end
L.scoreLine=scoreLine
-- "Equipped | Rank #6 | 12% of your gear score": where a worn item stands.
function L.equippedLine(item,ctx)
  local parts={"Equipped"}
  local rank=L.catalogRank and L.catalogRank(item,ctx,{confidence="complete",delta=0})
  if rank then parts[#parts+1]="Rank #"..rank end
  local s=ctx.profile and L.score(item,ctx.profile)
  local total=L.gearTotal and ctx.snapshot and L.gearTotal(ctx.snapshot.slots or {},ctx.profile)
  if s and s.value and total and total>0 then parts[#parts+1]=string.format("%.0f%% of your gear score",s.value/total*100) end
  return table.concat(parts," | ")
end
-- The second tooltip line: what it replaces and what the score leaves out.
function L.detailLine(r)
  local parts={}
  local f=r.future
  local notes=(f and f.notes) or r.notes
  local base=r.baseline and r.baseline[1]
  if (r.confidence=="complete" or f) and base and base.name then
    parts[#parts+1]="vs "..ns.plain(base.name)..(r.baseline[2] and r.baseline[2].name and " + "..ns.plain(r.baseline[2].name) or "")
  end
  local n=L.notesText(notes)
  if n then parts[#parts+1]=n end
  if #parts==0 then return end
  return table.concat(parts," - ")
end
-- The tooltip's one line (Michael, 2026-12-11: as short as a tooltip line can be): an arrow and
-- the change, the item it's measured against dimmed ("^ +1.3%  vs Pauldron of Order"). The rank,
-- the build and what the score leaves out come with Shift held.
local ARROWS={up="Interface\\Buttons\\Arrow-Up-Up",down="Interface\\Buttons\\Arrow-Down-Up"}
local function arrow(dir,c)
  local path=ARROWS[dir]
  if not (path and ns.art and ns.art.hasFile and ns.art.hasFile(path)) then return "" end
  return string.format("|T%s:12:12:0:%d:32:32:0:32:0:32:%d:%d:%d|t",path,dir=="up" and -2 or 2,
    math.floor(c[1]*255),math.floor(c[2]*255),math.floor(c[3]*255))
end
local function change(res,c)
  local up=(res.percent or res.delta or 0)>=0
  local dir=res.verdict=="sidegrade" and "" or arrow(up and "up" or "down",c)
  local v=res.percent and pct(res.percent) or pct(nil,res.delta)
  return dir..(res.estimate and "~" or "")..v
end
local function against(r)
  local base=r.baseline and r.baseline[1]
  if not (base and base.name) then return "" end
  return "  |cff9ea4aavs "..ns.plain(base.name)..(r.baseline[2] and r.baseline[2].name and " + "..ns.plain(r.baseline[2].name) or "").."|r"
end
function L.tipLine(item,ctx,r)
  if r.confidence=="complete" and not r.noValue then
    local c=SCORE_COLORS[r.verdict] or SCORE_COLORS.sidegrade
    if r.baselineScore==0 and not r.percent then return arrow("up",c).."Fills an empty slot",r.verdict end
    return change(r,c)..against(r),r.verdict
  end
  local f=r.future
  if r.verdict=="cannotEquip" and f and not f.noValue then
    if f.baselineScore==0 and not f.percent then return "Lv "..f.level..": fills an empty slot","future" end
    return "Lv "..f.level..": "..change(f,SCORE_COLORS.future)..against(r),"future"
  end
  local text,kind=scoreLine(item,ctx,r)
  return ns.plain(text),kind
end
-- The Shift line: rank, build, what the score leaves out.
function L.shiftLine(item,ctx,r)
  local parts={}
  local rank=r.confidence=="complete" and L.catalogRank(item,ctx,r)
  if rank then parts[#parts+1]="Rank #"..rank end
  if ctx.profile and ctx.profile.label then parts[#parts+1]="for "..ctx.profile.label end
  local n=L.notesText((r.future and r.future.notes) or r.notes)
  if n then parts[#parts+1]=n end
  if #parts==0 then return end
  return ns.plain(table.concat(parts," - "))
end
local function shiftHeld() return type(IsShiftKeyDown)=="function" and IsShiftKeyDown() and true or false end
-- What a tooltip got, kept per item while nothing that decides it changes (2026-12-10: each
-- hover built a context and compared the item again, ~19 KB of garbage a tooltip): the loot
-- version (any refresh), your level, the build, the talent path and the alternate-builds switch,
-- and at most L.TIP_KEEP seconds (the catalog rank can arrive later).
L.TIP_KEEP=5
local tipMemo,tipMemoVersion={},nil
local function now() return type(GetTime)=="function" and GetTime() or 0 end
local function memoFresh(m,db,cdb)
  return m.level==L.call(UnitLevel,"player") and m.pk==cdb.lootProfileKey and m.lp==cdb.lootProfile
    and m.tv==ns.talentVersion and m.tp==(db.lootTooltipProfiles and true or false)
    and m.sh==shiftHeld() and now()-m.at<L.TIP_KEEP
end
function L.annotate(tip,ref)
  local db=ns.db()
  if db.noLootHints or not tip or not ref then return end
  local item=L.item(ref);if not item then return end
  if item.classID and item.classID~=2 and item.classID~=4 then return end
  -- Advice belongs to this native tooltip build, not the loot cache version. Async
  -- data events must not duplicate shared content; the client's clear/hide hooks reset it.
  local key=item.key
  if tip.codexLootKey==key then return end
  if tipMemoVersion~=L.version then tipMemo,tipMemoVersion={},L.version end
  local cdb=ns.charDB and ns.charDB() or {}
  local m=key and tipMemo[key]
  if m and m.state==item.state and memoFresh(m,db,cdb) then
    tip.codexLootKey=key;tip.codexLootRef=ref
    for _,l in ipairs(m.lines) do tip:AddLine(l[1],l[2],l[3],l[4],l[5]) end
    L.tipMemoHits=(L.tipMemoHits or 0)+1
    return
  end
  local lines={}
  local function add(text,r,g,b,wrap)
    lines[#lines+1]={text,r,g,b,wrap}
    tip:AddLine(text,r,g,b,wrap)
  end
  if key then
    tipMemo[key]={lines=lines,state=item.state,level=L.call(UnitLevel,"player"),pk=cdb.lootProfileKey,lp=cdb.lootProfile,
      tv=ns.talentVersion,tp=db.lootTooltipProfiles and true or false,sh=shiftHeld(),at=now()}
  end
  local ctx=L.context()
  tip.codexLootKey=key;tip.codexLootRef=ref
  -- The item you're wearing: its standing, not a comparison with itself.
  local snap=ctx.snapshot and ctx.snapshot.equipmentKnown~=false and ctx.snapshot.slots or {}
  for _,n in ipairs(L.slotOrder or {}) do
    local worn=snap[n]
    if worn and worn.key==key then
      local text=L.equippedLine(item,ctx)
      add(SCORE_ICON..ns.plain(text),0.88,0.86,0.70)
      return
    end
  end
  local r=L.compare(item,ctx)
  local line,kind=L.tipLine(item,ctx,r)
  local color=SCORE_COLORS[kind] or {0.74,0.80,0.84}
  add(SCORE_ICON..line,color[1],color[2],color[3])
  -- a score still loading is asked again at the next hover
  if (kind=="loading" or kind=="needsReview") and key then tipMemo[key]=nil end
  if shiftHeld() then
    local detail=L.shiftLine(item,ctx,r)
    if detail then add("   "..detail,0.62,0.66,0.70,true) end
  end
  if db.lootTooltipProfiles and ctx.profile then
    for _,path in ipairs((ns.TALENT_PATHS or {})[ctx.class] or {}) do
      if path.key~=ctx.profile.key then
        local other=L.context({profileKey=path.key})
        local alternate=L.compare(item,other)
        local text,kind=L.tipLine(item,other,alternate)
        local c=SCORE_COLORS[kind] or {0.74,0.80,0.84}
        add("   "..ns.plain(other.profile.label)..": "..text:gsub("  |cff9ea4aavs .-|r",""),c[1],c[2],c[3])
      end
    end
  end
end

function L.showItemTooltip(owner,ref,anchor)
  local tip=GameTooltip
  local link=L.itemKey(ref)
  if tip and link and type(tip.SetHyperlink)=="function" then
    tip:SetOwner(owner,anchor or "ANCHOR_RIGHT")
    if pcall(tip.SetHyperlink,tip,link) then tip:Show();return end
  end
  ns.art.showTip(owner)
end

function L.hideItemTooltip(owner)
  if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end
function L.rewardAdvice()
  local out={state="complete",rows={}}
  local pending,best,bestDelta=false,nil,-math.huge
  local count=tonumber(call(GetNumQuestChoices)) or 0
  for i=1,count do
    local link=call(GetQuestItemLink,"choice",i)
    local it=link and L.item(link)
    if not it or it.state=="loading" or not it.classID then pending=true
    elseif it.classID==2 or it.classID==4 then
      local r=L.compare(it);out.rows[#out.rows+1]={index=i,item=it,result=r}
      if r.verdict=="needsReview" or r.verdict=="loading" then pending=true
      elseif r.verdict=="upgrade" and (r.delta or 0)>bestDelta then best=i;bestDelta=r.delta or 0 end
    end
  end
  if pending then out.state="pending" else out.bestChoice=best end
  return out
end
local mark,run= nil,0
local function rewardButton(i)
  local list=type(QuestInfoRewardsFrame)=="table" and QuestInfoRewardsFrame.RewardButtons
  for _,b in ipairs(type(list)=="table" and list or {}) do
    if b.type=="choice" and call(b.GetID,b)==i then return b end
  end
  return _G["QuestInfoRewardsFrameQuestInfoItem"..i] or _G["QuestRewardItem"..i]
end
local function refreshRewards(token,attempt)
  if token~=run then return end
  if mark then mark:Hide() end
  if ns.db().noLootRewards then return end
  local advice=L.rewardAdvice()
  L.lastRewardAdvice=advice
  if advice.state=="pending" then
    if attempt<4 then ns.after(0.5,function() refreshRewards(token,attempt+1) end) end
    return
  end
  local index=advice.bestChoice;local b=index and rewardButton(index)
  if not b then return end
  if not mark then
    -- on UIParent, anchored to the reward (never inside the quest window: its controller code walks its children)
    mark=CreateFrame("Frame","LevelingCodexLootRewardMark",UIParent)
    mark:SetSize(20,20);mark:EnableMouse(false)
    mark:SetScript("OnUpdate",function(self) local a=self.anchor; if not (a and a.IsVisible and a:IsVisible()) then self:Hide() end end)
    mark.label=mark:CreateFontString(nil,"OVERLAY","GameFontNormal")
    mark.label:SetAllPoints();mark.label:SetText("+")
  end
  mark.anchor=b;ns.stackAbove(mark,b);mark:ClearAllPoints();mark:SetPoint("TOPRIGHT",b,"TOPRIGHT",4,4)
  mark:Show()
end
local hooked={}
local function itemTip(tip,ref)
  local _,link=call(tip.GetItem,tip);ref=link or ref
  if ref then L.annotate(tip,ref) end
end
local function vendorTip(tip)
  if ns.db().noLootHints then return end
  local _,unit=call(tip.GetUnit,tip)
  if not unit or call(UnitCanAttack,"player",unit) then return end
  local guid=call(UnitGUID,unit)
  local id=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
  if not id then return end
  local data=ns.lootData;local ids=data and data.byCreature[id]
  local seen,n={},0
  for _,sid in ipairs(ids or {}) do
    local s=data.sources[sid];local it=s and s.type=="vendor" and data.items[s.item]
    if it and not seen[it.id] then
      local r=L.compare(it)
      if r.verdict=="upgrade" or r.verdict=="needsReview" then
        tip:AddLine(ns.plain("Codex vendor: "..it.name.." - "..L.labels[r.verdict]),1,0.82,0,true)
        seen[it.id]=true;n=n+1;if n>=3 then break end
      end
    end
  end
end
local function hookTip(tip)
  if not tip or hooked[tip] then return end
  hooked[tip]=true
  local function clear(self) self.codexLootKey=nil;self.codexLootRef=nil end
  if type(tip.HookScript)=="function" then
    pcall(tip.HookScript,tip,"OnTooltipSetItem",function(self) ns.perfRun("LootHints.lua tooltip",itemTip,self) end)
    pcall(tip.HookScript,tip,"OnTooltipSetUnit",vendorTip)
    pcall(tip.HookScript,tip,"OnTooltipCleared",clear)
    pcall(tip.HookScript,tip,"OnHide",clear)
  end
  if type(hooksecurefunc)=="function" then
    for _,method in ipairs({"SetBagItem","SetInventoryItem","SetHyperlink","SetLootItem","SetLootRollItem","SetQuestItem",
      "SetQuestLogItem","SetMerchantItem","SetTradeSkillItem","SetCraftItem"}) do
      if type(tip[method])=="function" then
        pcall(hooksecurefunc,tip,method,function(self)
          ns.perfRun("LootHints.lua tooltip",itemTip,self)
        end)
      end
    end
  end
end
function L.refreshHints()
  hookTip(GameTooltip);hookTip(ItemRefTooltip)
end
if type(CreateFrame)=="function" then
  local f=CreateFrame("Frame")
  for _,ev in ipairs({"PLAYER_LOGIN","ADDON_LOADED","QUEST_COMPLETE","QUEST_FINISHED","QUEST_DETAIL","QUEST_PROGRESS"}) do pcall(f.RegisterEvent,f,ev) end
  if ns.perfWatch then ns.perfWatch(f, "LootHints.lua") end
  f:SetScript("OnEvent",function(_,event)
    L.refreshHints()
    if event:find("^QUEST_") then
      run=run+1;if mark then mark:Hide() end
      if event=="QUEST_COMPLETE" then refreshRewards(run,1) end
    end
  end)
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
  pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Item,function(tip,data) ns.perfRun("LootHints.lua tooltip",itemTip,tip,data and data.id) end)
end
-- The client owns tooltip visibility and rebuilding. Loot refreshes only invalidate
-- comparison data; never hide, clear or rebuild a shared tooltip from those callbacks.
