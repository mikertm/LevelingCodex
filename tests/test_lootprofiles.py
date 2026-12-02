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
          local p=ns.loot.profile({class="DRUID"}); assert(p.weapon.feral)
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

if __name__=='__main__': unittest.main()
