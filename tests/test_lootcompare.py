"""Pure equipment/configuration tests. Game API behavior is tested in scenarios.lua."""
from pathlib import Path
import unittest
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]


class LootCompareTests(unittest.TestCase):
    def setUp(self):
        self.lua = LuaRuntime(unpack_returned_tuples=True)
        self.lua.execute('ns={loot={}}; function load_module(s) assert(loadstring(s))("LevelingCodex",ns) end')
        path = ROOT/'LootCompare.lua'
        self.assertTrue(path.exists(), 'equipment comparison engine is missing')
        self.lua.globals().load_module(path.read_text())
        self.lua.execute('''
          L=ns.loot
          function item(id,str,slot)
            return {id=id,key=tostring(id),name="Gear",slot=slot or "INVTYPE_CHEST",requiredLevel=1,
              classID=4,subclassID=1,stats={str=str},restrictions={},effects={},state="ready",
              complete={stats=true,restrictions=true,effects=true}}
          end
          function ctx()
            return {class="WARRIOR",race="Human",faction="Alliance",level=60,
              profile={weights={str=1},weapon={melee=1,ranged=0,feral=false}},
              proficiencies={armor=4,dualWield=true,shield=true,weapons={[7]=true}},
              snapshot={slots={[5]=item(1,100),[11]=item(2,50,"INVTYPE_FINGER"),
                [12]=item(3,75,"INVTYPE_FINGER"),[16]=item(4,50,"INVTYPE_WEAPON"),
                [17]=item(5,30,"INVTYPE_SHIELD")},equipmentKnown=true}}
          end
        ''')

    def test_haste_lines_are_scored(self):
        self.lua.execute('''
          local c=ctx(); c.profile.weights={str=1,haste=8}
          local a=item(10,90); a.warnings={"Equip: Increases your attack speed and casting speed by 2%."}
          local r=L.compare(a,c)
          assert(r.verdict=="upgrade" and not r.estimate and math.abs(r.delta-6)<0.01,"2% haste is worth 16: "..tostring(r.delta))
        ''')

    def test_deadband_and_empty(self):
        self.lua.execute('''
          for _,v in ipairs({{102,"upgrade"},{101,"sidegrade"},{99,"sidegrade"},{98,"downgrade"}}) do
            assert(L.compare(item(10,v[1]),ctx()).verdict==v[2], v[2])
          end
          local c=ctx(); c.snapshot.slots[5]=false
          local r=L.compare(item(10,1),c); assert(r.verdict=="upgrade" and r.percent==nil)
          c.snapshot.slots[5]=item(1,0); r=L.compare(item(10,0),c); assert(r.verdict=="sidegrade" and r.noValue, "nothing the build uses says so")
        ''')

    def test_second_audit_gaps(self):
        self.lua.execute('''
          -- A wand's DPS counts for a caster; two wands with the same stats differ by damage.
          local caster={weights={int=1,sp=1.8},weapon={melee=0,ranged=0,wand=1}}
          local function wand(dps) local w=item(20,0,"INVTYPE_RANGEDRIGHT"); w.classID=2; w.subclassID=19; w.stats={}; w.damage=dps; w.speed=1.5; return w end
          assert(L.score(wand(20),caster).value==20 and L.score(wand(11),caster).value==11, "wand DPS counts")
          -- Librams, idols and totems are one class each.
          local relic=item(21,0,"INVTYPE_RELIC"); relic.subclassID=7; relic.stats={}
          local c=ctx(); local r=L.compare(relic,c)
          assert(r.verdict=="cannotEquip" and r.reason=="Your class can't use librams", tostring(r.reason))
          -- An older "damage and healing" line heals too; Forever's split healing gear doesn't double.
          local healer={weights={heal=1.4,sp=0.4},weapon={}}
          local a=item(22,0); a.stats={sp=10}; local b=item(23,0); b.stats={sp=10,heal=30}
          assert(math.abs(L.score(a,healer).value-18)<1e-6 and math.abs(L.score(b,healer).value-46)<1e-6)
          a.spDamageOnly=true; assert(math.abs(L.score(a,healer).value-4)<1e-6, "spell damage alone doesn't heal")
          -- Why nothing counts.
          local t=item(24,0,"INVTYPE_TRINKET"); t.stats={}; t.warnings={"Use: Increases armor by 520 for 20 sec."}
          c=ctx(); c.snapshot.slots[13]=false; c.snapshot.slots[14]=false
          r=L.compare(t,c); assert(r.noValue and r.reason=="Only its use effect: not scored", tostring(r.reason))
          local n=item(25,0,"INVTYPE_NECK"); n.stats={resFire=10}; c.snapshot.slots[2]=false
          r=L.compare(n,c); assert(r.noValue and r.reason=="Resistances only: not part of the score", tostring(r.reason))
          n.stats={}; r=L.compare(n,c); assert(r.reason=="No stats listed: read the tooltip", tostring(r.reason))
          n.random=true; n.complete.stats=false; r=L.compare(n,c); assert(r.reason:find("random bonus",1,true), tostring(r.reason))
          -- Replacing an enchanted item says the enchant goes.
          c=ctx(); c.snapshot.slots[5].notes={"Enchant not counted"}; c.snapshot.slots[5].name="Old Vest"
          r=L.compare(item(10,150),c)
          local found=false; for _,x in ipairs(r.notes) do if x=="You'd lose the enchant on Old Vest" then found=true end end
          assert(found, "the enchant note names the worn item")
        ''')

    def test_paired_slots_unique_and_hands(self):
        self.lua.execute('''
          local c=ctx(); local r=L.compare(item(9,60,"INVTYPE_FINGER"),c)
          assert(r.verdict=="upgrade" and r.replacedSlots[1]==11)
          local i=item(9,90,"INVTYPE_FINGER"); i.restrictions.unique="u"
          c.snapshot.slots[12].restrictions.unique="u"
          r=L.compare(i,c); assert(r.replacedSlots[1]==12)
          r=L.compare(item(10,70,"INVTYPE_2HWEAPON"),ctx())
          assert(r.verdict=="downgrade" and #r.replacedSlots==2)
          c=ctx(); c.snapshot.slots[16]=item(8,90,"INVTYPE_2HWEAPON"); c.snapshot.slots[17]=false
          r=L.compare(item(10,60,"INVTYPE_WEAPON"),c)
          assert(r.verdict=="downgrade" and r.estimate and r.replacedSlots[1]==16, "a one-hander is rated against the two-hander")
          r=L.compare(item(11,60,"INVTYPE_SHIELD"),c)
          assert(r.verdict=="needsReview" and r.reason:find("one-hand weapon",1,true), "an off-hand behind a two-hander says why")
        ''')

    def test_restrictions_and_unknowns(self):
        self.lua.execute('''
          local i=item(9,110); i.requiredLevel=61
          local r=L.compare(i,ctx())
          assert(r.verdict=="cannotEquip" and r.future and r.future.level==61 and r.future.verdict=="upgrade", "a future item is rated for its level")
          i.requiredLevel=1; i.restrictions.classes={"MAGE"}
          r=L.compare(i,ctx())
          assert(r.verdict=="cannotEquip" and not r.future)
          i.restrictions={}; i.complete.effects=false; i.warnings={"Use: Does a thing."}
          r=L.compare(i,ctx())
          assert(r.verdict=="upgrade" and r.estimate and r.notes[1]=="Use effect not counted", "an effect makes an estimate, not a blank")
          i.complete.effects=true; i.complete.stats=false
          assert(L.compare(i,ctx()).verdict=="needsReview")
          i.complete.stats=true; local c=ctx(); c.snapshot.slots[5]=nil
          assert(L.compare(i,c).verdict=="needsReview")
        ''')

    def test_feral_weapon_and_set(self):
        self.lua.execute('''
          local c=ctx()
          local i=item(9,100)
          assert(L.compare(i,c).verdict=="sidegrade")
          i.restrictions.set=1
          local r=L.compare(i,c)
          assert(r.verdict=="sidegrade" and r.estimate and r.notes[1]=="Set bonus not counted")
        ''')

    def test_unknown_proficiency_is_not_a_known_rejection(self):
        self.lua.execute('''
          local c=ctx();c.proficiencies={armor=1,armorKnown=false,weapons={},weaponKnown=false}
          local i=item(9,110);i.subclassID=4
          assert(L.compare(i,c).verdict=="upgrade", "a level 60 warrior wears plate")
          c.level=30; local r=L.compare(i,c)
          assert(r.verdict=="cannotEquip" and r.reason=="Armor proficiency required")
          c.class="MAGE"; c.level=60; assert(L.compare(i,c).verdict=="cannotEquip")
          c.class="UNKNOWN"; r=L.compare(i,c); assert(r.verdict=="upgrade" and r.estimate)
          c=ctx(); c.level=30; i.requiredLevel=40
          r=L.compare(i,c); assert(r.verdict=="cannotEquip" and r.future and r.future.verdict=="upgrade", "plate is rated for level 40")
          local w=item(12,110,"INVTYPE_WEAPONMAINHAND"); w.classID=2; w.subclassID=1; w.damage=10
          r=L.compare(w,ctx()); assert(r.verdict=="upgrade" and r.estimate and r.notes[1]:find("rain",1,true), "an untrained weapon says to train it")
          w.subclassID=19; assert(L.compare(w,ctx()).verdict=="cannotEquip", "a warrior can't use a wand")
        ''')

    def test_unread_equipment_snapshot_never_uses_stale_gear_conclusively(self):
        self.lua.execute('''
          local c=ctx();c.snapshot.equipmentKnown=false
          assert(L.compare(item(9,110),c).verdict=="needsReview")
        ''')

    def test_unknown_paired_slot_prevents_a_false_downgrade(self):
        self.lua.execute('''
          local c=ctx();c.snapshot.slots[11]=item(1,100,"INVTYPE_FINGER");c.snapshot.slots[12]=nil
          assert(L.compare(item(9,90,"INVTYPE_FINGER"),c).verdict=="needsReview")
          c.snapshot.slots[12]=false
          assert(L.compare(item(9,90,"INVTYPE_FINGER"),c).verdict=="upgrade")
        ''')

    def test_same_cached_unique_item_cannot_fill_a_second_slot(self):
        self.lua.execute('''
          local c=ctx();local i=item(9,90,"INVTYPE_FINGER");i.restrictions.unique="u"
          c.snapshot.slots[11]=i;c.snapshot.slots[12]=item(2,10,"INVTYPE_FINGER")
          local r=L.compare(i,c)
          assert(r.verdict=="sidegrade" and r.replacedSlots[1]==11)
        ''')

    def test_unknown_weapon_damage_cannot_get_a_conclusive_score(self):
        self.lua.execute('''
          local c=ctx();local i=item(9,100,"INVTYPE_WEAPONMAINHAND");i.classID=2;i.subclassID=7
          assert(L.compare(i,c).verdict=="needsReview")
          i.damage=10
          assert(L.compare(i,c).verdict=="upgrade")
        ''')

    def test_target_variants_and_partial_bags(self):
        path = ROOT/'LootTargets.lua'
        self.assertTrue(path.exists(), 'target tracking is missing')
        self.lua.execute('''
          saved={}; ns.charDB=function() return saved end
          snapshot={slots={},bagLinks={},bagsKnown=true,equipmentKnown=true}
          L.snapshot=function() return snapshot end
          L.item=function(ref) return {id=123,key=ref,link=ref,name=ref} end
          L.subscribe=function(f) onrefresh=f end
        ''')
        self.lua.globals().load_module(path.read_text())
        self.lua.execute('''
          local a=L.track("item:123:0:1"); local b=L.track("item:123:0:2")
          assert(a~=b and #L.targets()==2)
          snapshot.bagLinks["item:123:0:1"]=1; L.refreshTargets()
          assert(L.targets("obtained")[1].key==a)
          snapshot.bagsKnown=false; snapshot.bagLinks={}; L.refreshTargets()
          assert(#L.targets("obtained")==1)
          snapshot.bagsKnown=true;snapshot.bagLinks["item:123:0:1"]=1
          assert(L.setTargetState(a,"tracked")); assert(#L.targets("tracked")==2)
          L.refreshTargets(); assert(#L.targets("tracked")==2,"explicit restore survives an ownership refresh")
          snapshot.bagLinks={};L.refreshTargets()
          snapshot.bagLinks["item:123:0:1"]=1;L.refreshTargets()
          assert(#L.targets("obtained")==1,"a later acquisition still completes the target")
          assert(L.setTargetState(a,"dismissed")); assert(L.setTargetState(a,"tracked"))
        ''')


    def test_misc_weapons_and_fishing_poles_suit_every_class(self):
        # Michael (2026-12-02): a Mining Pick (Miscellaneous, subclass 14) said his warrior can't use it.
        self.lua.execute('''
          for _,c in ipairs({"WARRIOR","MAGE","ROGUE","PRIEST","DRUID","HUNTER","PALADIN","SHAMAN","WARLOCK"}) do
            for _,sub in ipairs({14,20}) do
              local pick=item(77,1,sub==20 and "INVTYPE_2HWEAPON" or "INVTYPE_WEAPONMAINHAND"); pick.classID=2; pick.subclassID=sub; pick.damage=1.5; pick.speed=2
              local x=ctx(); x.class=c; x.proficiencies={armor=1,weapons={},weaponKnown=true,dualWield=false,shield=false}
              local r=L.compare(pick,x)
              assert(r.verdict~="cannotEquip",c..": subclass "..sub.." can be equipped ("..tostring(r.reason)..")")
            end
          end
          local axe=item(78,1,"INVTYPE_2HWEAPON"); axe.classID=2; axe.subclassID=1; axe.damage=5; axe.speed=3
          local x=ctx(); x.class="MAGE"
          assert(L.compare(axe,x).verdict=="cannotEquip","a mage still can't use a two-handed axe")
        ''')

    def test_weapon_hands_speed_and_daggers(self):
        self.lua.execute('''
          local function weapon(id,dps,speed,slot,sub) local w=item(id,0,slot or "INVTYPE_WEAPON")
            w.classID=2; w.subclassID=sub or 7; w.stats={}; w.damage=dps; w.speed=speed; return w end
          local p={weights={},weapon={melee=10,ranged=0,off=0.4,share=0.5,ref=2.5}}
          local function v(it,hand) return L.score(it,p,hand).value end
          local function near(a,b,why) assert(math.abs(a-b)<1e-6,why..": "..a) end
          near(v(weapon(1,20,2.5),16),200,"reference speed")
          assert(v(weapon(1,20,3),16)>v(weapon(2,20,2),16),"a slow main hand hits harder")
          near(v(weapon(1,20,1.5),17),80,"an off-hand hits for its share, whatever its speed")
          p.weapon.dagger=0.6; near(v(weapon(1,20,2.5),16),120,"a dagger build")
          near(v(weapon(1,20,2.5,nil,15),16),200,"a dagger for it")
          p.weapon.dagger=nil; p.weapon.twoHand=1.1; near(v(weapon(1,20,2.5,"INVTYPE_2HWEAPON",8),16),220,"two-handed talent")
          near(v(weapon(1,20,2.5,"INVTYPE_2HWEAPON",20),16),0,"a fishing pole is no weapon")
        ''')

    def test_shield_tank_keeps_the_shield(self):
        self.lua.execute('''
          local c=ctx(); c.profile.role="Tank"; c.proficiencies.weapons[8]=true
          local big=item(30,400,"INVTYPE_2HWEAPON"); big.classID=2; big.subclassID=8; big.damage=40; big.speed=3
          local r=L.compare(big,c)
          assert(r.verdict=="downgrade" and r.reason=="Your build fights with a shield",tostring(r.verdict).." "..tostring(r.reason))
          c.profile.role="Melee damage"; assert(L.compare(big,c).verdict=="upgrade")
        ''')

    def test_two_hands_against_one_and_the_bag_partner(self):
        self.lua.execute('''
          local c=ctx(); c.proficiencies.weapons[8]=true
          local function w(id,dps,slot,sub) local x=item(id,0,slot); x.classID=2; x.subclassID=sub; x.damage=dps; x.speed=2.5; x.stats={}; return x end
          local two=w(40,100,"INVTYPE_2HWEAPON",8); local one=w(41,70,"INVTYPE_WEAPONMAINHAND",7)
          local shield=item(42,50,"INVTYPE_SHIELD"); shield.name="Old Shield"
          local all={[tostring(41)]=one,[tostring(42)]=shield}; L.item=function(k) return all[k] end
          c.snapshot.slots[16]=two; c.snapshot.slots[17]=false; c.snapshot.bagLinks={["41"]=1,["42"]=1}
          local r=L.compare(one,c)
          assert(r.verdict=="upgrade" and r.delta==20,"one-hander plus the bag's shield: "..tostring(r.delta))
          c.partners=nil; r=L.compare(shield,c); assert(r.verdict=="upgrade" and r.delta==20,"the shield plus the bag's one-hander")
          -- the other way round never swaps back
          c=ctx(); c.proficiencies.weapons[8]=true; c.snapshot.slots[16]=one; c.snapshot.slots[17]=false
          c.snapshot.bagLinks={["42"]=1}
          r=L.compare(two,c); assert(r.verdict=="downgrade","two-hander against the pair: "..tostring(r.delta))
          c=ctx(); c.snapshot.slots[16]=two; c.snapshot.slots[17]=false
          r=L.compare(shield,c); assert(r.confidence=="provisional","nothing to pair the shield with")
        ''')

    def test_effects_over_time_and_effect_only_gear(self):
        self.lua.execute('''
          local c=ctx(); c.profile.weights={str=1,ap=0.5}
          local function trinket(id,line,str) local t=item(id,str or 0,"INVTYPE_TRINKET"); t.name="Trinket "..id
            t.warnings={line}; t.complete.effects=false; return t end
          local use=trinket(50,"Use: Increases your Attack Power by 120 for 20 sec. (2 Min Cooldown)")
          assert(math.abs(L.score(use,c.profile).value-10)<1e-6,"20 of 120 seconds of 120 attack power")
          use.warnings[2]="Use: Increases your Attack Power by 120 for 20 sec. (2 min cooldown)"
          assert(math.abs(L.score(use,c.profile).value-10)<1e-6,"the same line twice counts once")
          local worn=trinket(51,"Use: Dispels magic. (5 Min Cooldown)")
          c.snapshot.slots[13]=worn; c.snapshot.slots[14]=worn
          local r=L.compare(item(52,5,"INVTYPE_TRINKET"),c)
          assert(r.confidence=="provisional" and r.reason:find("worn for its effect",1,true),tostring(r.reason))
          c.snapshot.slots[14]=false; r=L.compare(item(52,5,"INVTYPE_TRINKET"),c)
          assert(r.verdict=="upgrade" and r.confidence=="complete" and r.replacedSlots[1]==14,"the empty slot takes it")
        ''')

    def test_chance_on_hit_reads_the_damage(self):
        self.lua.execute('''
          local function one(text,id) return L.effectParts({"Chance on hit: "..text},id or 1) end
          local function dps(text,want) local r=one(text); local n=(r.procDps or 0)*60/1.9
            assert(math.abs(n-want)<0.01,text.." -> "..n.." not "..want) end
          dps("Wounds the target for 75 damage.",75)
          dps("Blasts a target for 90 to 110 Fire damage.",100)
          dps("Delivers a fatal wound for 100 to 200 Physical damage. Deals 75% increased damage to targets below 25% health.",150)
          dps("Wounds the target causing them to bleed for 70 damage over 7 sec.",70)
          dps("Poisons target for 10 Nature damage every 2 sec for 20 sec.",100)
          dps("Hurls a fiery ball that causes 80 Fire damage and an additional 18 damage over 6 sec.",98)
          dps("Inflict 42 Fire and 14 Frost damage, slow the target by 50% for 5 sec.",56)
          dps("Steals 56 life from target enemy.",56)
          dps("Heals wielder of 42 damage.",0)
          dps("Shields the wielder from physical damage, absorbing 83 to 128 damage. Lasts 20 sec.",0)
          local ap=one("Increases attack power by 84 for 10 sec.").stats.ap
          assert(ap and ap>20 and ap<27,"a buff counts the time it's up")
          assert(not one("Reduces target enemy's attack power by 84 for 30 sec.").stats.ap)
          assert(L.PROC_RATE[19019]==6,"measured rates by item")
          assert(one("Blasts a target for 60 Frost damage.",19019).procDps==6)
          local c=ctx(); local w=item(9,10,"INVTYPE_WEAPONMAINHAND"); w.classID=2;w.subclassID=7;w.damage=40;w.speed=2
          c.profile.weapon={melee=10}
          local base=L.score(w,c.profile).value
          w.warnings={"Chance on hit: Grants an extra attack on your next swing."}
          local up=L.score(w,c.profile).value-base; assert(up>5 and up<30,"extra attacks: "..up)
          c.profile.weapon={melee=0}
          w.warnings={"Chance on hit: Wounds the target for 75 damage."}; base=L.score(w,c.profile).value
          w.warnings={}; assert(L.score(w,c.profile).value==base,"a caster never swings it")
        ''')

    def test_hit_past_the_cap(self):
        self.lua.execute('''
          L.slotOrder={5,11,12,16,17}
          local c=ctx(); c.profile.weights={str=1,hit=10}; c.snapshot.slots[5].stats.hit=8
          local ring=item(60,60,"INVTYPE_FINGER"); ring.stats.hit=2
          local r=L.compare(ring,c); assert(math.abs(r.delta-10)<1e-6,"past 8% hit is worth nothing: "..r.delta)
          local both=item(61,60,"INVTYPE_FINGER"); both.stats.hit=2; both.stats.spellHit=2
          local r2=L.compare(both,c); assert(math.abs(r2.delta-r.delta)<1e-6,"one Hit listed twice counts once: "..r2.delta)
          c.profile.weights={str=1,hit=10,sp=1}; r=L.compare(ring,c); assert(math.abs(r.delta-30)<1e-6,"a caster's cap is 17%")
          c.profile.hitTalent=6; c.snapshot.slots[5].stats.hit=10
          r=L.compare(ring,c); assert(math.abs(r.delta-20)<1e-6,"talents fill 6 of the 17: "..r.delta)
          c.profile.hitTalent=nil; c.snapshot.slots[5].stats.hit=8
          c.level=50; r=L.compare(ring,c); assert(math.abs(r.delta-10)<1e-6,"below 60 the cap is 6%: "..r.delta)
          -- Giving up hit you were wasting costs nothing.
          c.level=60; c.profile.weights={str=1,hit=10}; c.snapshot.slots[5].stats.hit=8
          local worn=item(62,20,"INVTYPE_FINGER"); worn.stats.hit=2
          c.snapshot.slots[11]=worn; c.snapshot.slots[12]=worn
          local plain=item(63,30,"INVTYPE_FINGER"); r=L.compare(plain,c)
          assert(r.verdict=="upgrade" and math.abs(r.delta-10)<1e-6,"wasted hit isn't missed: "..r.delta)
        ''')

if __name__=='__main__':
    unittest.main()
