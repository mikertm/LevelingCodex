from pathlib import Path
import unittest
from lupa.lua51 import LuaRuntime
ROOT=Path(__file__).resolve().parents[1]


class LootProfileTests(unittest.TestCase):
    def setUp(self):
        self.lua=LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute('''
          saved={}; ns={loot={refresh=function() end},charDB=function() return saved end,
            TALENT_PATHS={DRUID={{key="guide",spec="Feral",role="Melee damage"},
              {key="balance",spec="Balance",role="Caster damage"}}}}
          function UnitClass() return "Druid","DRUID" end
          ns.talentPath=function() return ns.TALENT_PATHS.DRUID[1] end
          function load_module(s) assert(loadstring(s))("LevelingCodex",ns) end
        ''')
        p=ROOT/'LootProfiles.lua'
        self.assertTrue(p.exists(),'loot profiles are missing')
        self.lua.globals().load_module(p.read_text())

    def test_every_path_maps_and_feral(self):
        self.lua.execute('''
          local p=ns.loot.profile({class="DRUID",profileKey="guide"}); assert(p.weapon.melee>0,"a form swings with the weapon's DPS")
          assert(ns.loot.profile({class="DRUID",profileKey="balance"}).role=="Caster damage")
        ''')

    def test_every_real_path_maps(self):
        self.lua.globals().load_module((ROOT/'TalentPaths.lua').read_text(encoding='utf-8'))
        self.lua.execute('''
          for c,paths in pairs(ns.TALENT_PATHS) do for _,path in ipairs(paths) do
            local p=ns.loot.profile({class=c,profileKey=path.key})
            assert(p.key==path.key and p.class==c and next(p.weights),c..":"..path.key)
          end end
        ''')

    def test_code_roundtrip_and_invalid_preserves_profile(self):
        self.lua.execute('''
          assert(ns.loot.setProfile({class="DRUID",label="My profile",weights={str=3},weapon={feral=true}}))
          local code=ns.loot.profileCode(); ns.loot.resetProfile()
          assert(ns.loot.readProfileCode(code)); assert(ns.loot.profile().weights.str==3)
          assert(not ns.loot.readProfileCode("LCL1-DRUID-loadstring-danger"))
          assert(ns.loot.profile().weights.str==3)
          assert(not ns.loot.setProfile({class="DRUID",weights={str=0/0}}))
          assert(not ns.loot.setProfile({class="DRUID",weights={str=-1}}))
          assert(not ns.loot.setProfile({class="DRUID",weights={str=10001}}))
          assert(not ns.loot.readProfileCode(string.rep("x",4097)))
        ''')

    def test_invalid_numeric_tokens_cannot_replace_a_valid_profile(self):
        for token in ('.','1e','1e309','-1'):
            payload='Bad;str='+token+';feral=0'
            checksum=1
            for b in payload.encode(): checksum=(checksum*31+b)%65521
            self.lua.globals().badcode=f'LCL1-DRUID-{payload}-{checksum}'
            self.lua.execute('''
              assert(ns.loot.setProfile({class="DRUID",label="Keep",weights={str=3},weapon={feral=true}}))
              assert(not ns.loot.readProfileCode(badcode))
              assert(ns.loot.profile().weights.str==3)
            ''')

    def test_warrior_never_takes_agility_intellect_plate_over_strength_stamina(self):
        # Michael's report (2026-12-01): Embossed Plate Girdle of the Falcon (+9 Agi +9 Int) read as
        # an upgrade over Mail Combat Belt (+7 Str +6 Sta) for his warrior.
        self.lua.globals().load_module((ROOT/'TalentPaths.lua').read_text(encoding='utf-8'))
        self.lua.globals().load_module((ROOT/'LootCompare.lua').read_text(encoding='utf-8'))
        self.lua.execute('''
          local falcon={stats={armor=191,agi=9,int=9},complete={stats=true,effects=true}}
          local belt={stats={armor=118,str=7,sta=6},complete={stats=true,effects=true}}
          for _,key in ipairs({"guide","arms","fury"}) do
            local p=ns.loot.profile({class="WARRIOR",profileKey=key})
            assert(not p.weights.int and not p.weights.spi and not p.weights.sp,key..": a warrior values no caster stats")
            assert(p.weights.str>p.weights.agi,key..": strength beats agility for a warrior")
            local a,b=ns.loot.score(falcon,p).value,ns.loot.score(belt,p).value
            assert(b>a,key..": the strength belt wins ("..b.." vs "..a..")")
          end
          -- Michael's second report (2026-12-02): Heavy Mithril Gauntlet (268 armor with its +80, +8 Sta)
          -- against Ogre Grips (136 armor, +4 Str, +10 Sta) is an upgrade for a Protection warrior.
          local prot=ns.loot.profile({class="WARRIOR",profileKey="guide"})
          local gauntlet={stats={armor=268,sta=8},complete={stats=true,effects=true}}
          local grips={stats={armor=136,str=4,sta=10},complete={stats=true,effects=true}}
          local g,o=ns.loot.score(gauntlet,prot).value,ns.loot.score(grips,prot).value
          assert(g>o,"the armor gloves win for a tank ("..g.." vs "..o..")")
          local arms=ns.loot.profile({class="WARRIOR",profileKey="arms"})
          assert(ns.loot.score(grips,arms).value>ns.loot.score(gauntlet,arms).value,"Arms still takes the Strength gloves")
          local r=ns.loot.profile({class="ROGUE",profileKey="guide"})
          assert(r.weights.agi>r.weights.str,"a rogue still prefers agility")
        ''')

    def test_spent_talents_pick_the_profile(self):
        self.lua.globals().load_module((ROOT/'TalentPaths.lua').read_text(encoding='utf-8'))
        self.lua.execute('''
          UnitClass=function() return "Warrior","WARRIOR" end
          ns.talentTrees={WARRIOR={tabs={"Arms","Fury","Protection"},talents={
            {name="Deflection",tab=1},{name="Cruelty",tab=2},{name="Shield Specialization",tab=3},
            {name="Toughness",tab=3},{name="Anticipation",tab=3}}}}
          ns.talentPath=function() return {key="custom",spec="Custom",custom=true} end
          ns.talentPlan=function() return {{tree="Arms",from=10,to=40},{tree="Fury",from=41,to=60}} end
          ns.traitRanks=function() return {["shield specialization"]=5,toughness=5,anticipation=5,deflection=2,cruelty=1} end
          ns.loot.version=1
          local p=ns.loot.profile({class="WARRIOR"})
          assert(p.label=="Protection" and p.role=="Tank" and p.source=="talents","spent Protection talents beat an Arms plan: "..tostring(p.label))
          ns.traitRanks=function() return nil end; ns.loot.version=2
          assert(ns.loot.profile({class="WARRIOR"}).label=="Arms","without readable talents the plan decides")
          ns.traitRanks=function() return {["shield specialization"]=5,toughness=5,anticipation=5} end; ns.loot.version=3
          saved.lootProfileKey="fury"
          assert(ns.loot.profile({class="WARRIOR"}).label=="Fury","a profile you chose stays")
        ''')

    def test_following_a_path_that_starts_in_another_tree(self):
        for f in ('TalentTreeData.lua','TalentPaths.lua'):
            self.lua.globals().load_module((ROOT/f).read_text(encoding='utf-8'))
        self.lua.execute('''
          local chosen
          ns.talentPath=function() return chosen end
          -- your talents = the path's own points up to a level
          local function at(class,key,level)
            UnitClass=function() return class,class end
            for _,p in ipairs(ns.TALENT_PATHS[class]) do if p.key==key then chosen=p end end
            local r={}
            for _,t in ipairs(chosen.plan) do if t.from<=level then
              local n=t.name:lower(); r[n]=(r[n] or 0)+math.min(t.to,level)-t.from+1 end end
            ns.traitRanks=function() return r end; ns.loot.version=(ns.loot.version or 0)+1
            return ns.loot.profile({class=class,level=level}).label
          end
          local wrong={}
          for class,paths in pairs(ns.TALENT_PATHS) do for _,p in ipairs(paths) do if p.plan then
            for l=10,60 do local got=at(class,p.key,l)
              if got~=p.spec and not ((p.spec=="Holy" and class=="PALADIN" and l<28 and got=="Retribution")
                or (p.spec=="Restoration" and class=="SHAMAN" and l<20 and got=="Elemental")) then
                wrong[#wrong+1]=class.." "..p.key.." "..l.." -> "..got end end
          end end end
          assert(#wrong==0,table.concat(wrong,", "))
          -- talents that left the path decide at once
          assert(at("PRIEST","holy",30)=="Holy")
          ns.traitRanks=function() return {["spirit tap"]=5,blackout=5,["shadow focus"]=5} end; ns.loot.version=999
          assert(ns.loot.profile({class="PRIEST",level=24}).label=="Shadow","a Shadow build is Shadow whatever path was picked")
        ''')

    def test_spec_weights_after_the_2027_comparison(self):
        self.lua.execute('''
          local function w(c,s,l,have) return (ns.loot.specWeights(c,s,function(n) return have and have[n] or 0,5 end,l)) end
          local a=w("MAGE","Arcane",30)
          assert(a.sp>a.int and a.int>a.spi and a.spArcane>a.spFire*3,"an Arcane mage takes spell power over Spirit")
          local d=w("WARLOCK","Destruction",30); assert(d.spShadow>d.spFire,"Shadow Bolt is the filler")
          d=w("WARLOCK","Destruction",45,{Incinerate=5}); assert(d.spFire>d.spShadow,"Incinerate is the filler")
          for _,x in ipairs{{"PRIEST","Shadow",.5},{"MAGE","Frost",1},{"PALADIN","Holy",.5}} do
            local v=w(x[1],x[2],60); assert(math.abs(v.haste/v.crit-x[3])<0.01,x[2].." haste") end
          assert(w("WARRIOR","Arms",59).sta>w("WARRIOR","Arms",60).sta and w("ROGUE","Combat",40).sta<w("WARRIOR","Arms",40).sta,"Stamina")
          assert(w("PALADIN","Holy",60).crit>20,"Illumination")
        ''')

    def test_every_spec_has_forever_weights_and_sane_picks(self):
        self.lua.globals().load_module((ROOT/'TalentTreeData.lua').read_text(encoding='utf-8'))
        self.lua.globals().load_module((ROOT/'TalentPaths.lua').read_text(encoding='utf-8'))
        self.lua.globals().load_module((ROOT/'LootCompare.lua').read_text(encoding='utf-8'))
        self.lua.execute((ROOT/'Data.lua').read_text(encoding='utf-8'))
        self.lua.execute('''
          local function item(st) return {stats=st,complete={stats=true,effects=true}} end
          local strPlate=item({str=10,sta=8,armor=300})
          local agiInt=item({agi=10,int=10,armor=300})
          local agiMail=item({agi=12,sta=6,armor=200})
          local strMail=item({str=12,sta=6,armor=200})
          local caster=item({int=8,sp=12,sta=4,armor=50})
          local brute=item({str=10,agi=10,sta=4,armor=50})
          local tankPiece=item({sta=12,defense=6,armor=400})
          local dpsPiece=item({str=12,agi=8,sta=3,armor=400})
          local function score(p,it) return ns.loot.score(it,p).value end
          for c,paths in pairs(ns.TALENT_PATHS) do for _,path in ipairs(paths) do
            if path.key~="custom" then
              local p=ns.loot.profile({class=c,profileKey=path.key,level=60})
              local spec=ns.loot.SPECS[c] and ns.loot.SPECS[c][path.spec]
              assert(spec,c..": "..tostring(path.spec).." has no Forever weights")
              local id=c..":"..path.spec
              assert(p.weights.hit==p.weights.spellHit and p.weights.crit==p.weights.spellCrit,id..": Forever's Hit and Crit are one stat")
              if spec.kind=="caster" or spec.kind=="healer" then
                assert(score(p,caster)>score(p,brute),id..": a caster item beats a strength/agility one")
                assert(not p.weights.str and not p.weights.ap,id..": casters ignore strength and attack power")
              end
              if spec.kind=="tank" then assert(score(p,tankPiece)>score(p,dpsPiece),id..": a tank takes Stamina, Defense and armor") end
              -- (Retribution: Champion of the Light turns Intellect into spell damage in Forever.)
              if c=="WARRIOR" or (c=="PALADIN" and path.spec=="Protection") then
                assert(score(p,strPlate)>score(p,agiInt),id..": Strength plate beats Agility/Intellect plate")
              end
              if c=="HUNTER" or c=="ROGUE" then
                assert(score(p,agiMail)>=score(p,strMail)*0.95,id..": Agility is at least as good as Strength")
              end
            end
          end end
          -- Mental Dexterity: an Enhancement shaman's Intellect grows with the talent's ranks.
          local low=ns.loot.profile({class="SHAMAN",profileKey="guide",level=10}).weights.int
          local high=ns.loot.profile({class="SHAMAN",profileKey="guide",level=60}).weights.int
          assert(high>low+1,"Mental Dexterity adds Intellect ("..low.." -> "..high..")")
          -- Forever: healing gear also gives a third as much spell damage.
          local mage=ns.loot.profile({class="MAGE",profileKey="guide",level=60})
          assert(score(mage,item({heal=30}))>0,"bonus healing counts a third for a caster")
        ''')

    def test_share_code_keeps_the_whole_weapon_policy(self):
        self.lua.execute('''
          local weapon={melee=7.5,ranged=1,speed=0.5,wand=0.5,off=0.7,share=0.35,ref=1.7,dagger=0.6,daggerSpeed=1.45,twoHand=1.06,swing=2.5}
          assert(ns.loot.setProfile({class="DRUID",role="Tank",label="All",weights={str=3},weapon=weapon}))
          local code=ns.loot.profileCode(); ns.loot.resetProfile(); assert(ns.loot.readProfileCode(code))
          local p=ns.loot.profile()
          for k,v in pairs(weapon) do assert(p.weapon[k]==v,k.." lost") end
          assert(p.role=="Tank","a tank stays a tank")
          -- A profile saved when forms ignored the weapon counts it now.
          assert(ns.loot.setProfile({class="DRUID",label="Old",weights={str=3},weapon={feral=true,melee=0}}))
          assert(ns.loot.profile().weapon.melee>0)
        ''')

    def test_levels_and_weapon_policy(self):
        self.lua.globals().load_module((ROOT/'TalentTreeData.lua').read_text(encoding='utf-8'))
        self.lua.globals().load_module((ROOT/'TalentPaths.lua').read_text(encoding='utf-8'))
        self.lua.execute((ROOT/'Data.lua').read_text(encoding='utf-8'))
        self.lua.execute('''
          local function p(class,key,level) return ns.loot.profile({class=class,profileKey=key,level=level}) end
          for _,k in ipairs({{"WARRIOR","arms"},{"ROGUE","guide"},{"MAGE","fire"},{"PRIEST","holy"},{"PALADIN","prot"}}) do
            local a,b,c=p(k[1],k[2],20).weights,p(k[1],k[2],40).weights,p(k[1],k[2],60).weights
            assert(a.crit<b.crit and b.crit<c.crit,k[1]..": 1% crit is worth more the higher the level")
          end
          assert(p("WARRIOR","arms",60).weapon.off<0.5,"an off-hand hits for less than half")
          assert(p("ROGUE","guide",60).weapon.off>p("WARRIOR","fury",60).weapon.off,"Combat's off-hand talent")
          assert(p("HUNTER","bm",60).weapon.ranged>p("HUNTER","bm",60).weapon.melee)
          -- Casters: spells grow faster than weapons, so 1% crit is worth less at 30.
          local m30,m60=p("MAGE","guide",30).weights,p("MAGE","guide",60).weights
          assert(m30.crit<m60.crit*0.3)
          assert(p("MAGE","guide",60).hitTalent==6 and p("ROGUE","guide",60).hitTalent==3 and p("WARRIOR","arms",60).hitTalent==0)
          -- Drinking less matters more while you level.
          assert(p("MAGE","guide",30).weights.spi>p("MAGE","guide",60).weights.spi)
        ''')

if __name__=='__main__': unittest.main()
