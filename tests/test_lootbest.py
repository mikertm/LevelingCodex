"""The loot data and rules the Best upgrades page stands on."""
import json
import unittest
from pathlib import Path
from lupa.lua51 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
REF = json.loads((ROOT/'tools/reference/loot.json').read_text(encoding='utf-8'))


class LootBestTests(unittest.TestCase):
    def test_levels_run_beside_the_slots(self):
        lua = LuaRuntime(unpack_returned_tuples=True)
        lua.execute('ns={} function load_module(s) assert(loadstring(s))("LevelingCodex",ns) end')
        lua.globals().load_module((ROOT/'LootData.lua').read_text(encoding='utf-8'))
        lua.execute('''
          for slot,ids in pairs(ns.lootData.bySlot) do
            local levels=ns.lootData.bySlotLevel[slot]
            assert(#levels==#ids,slot)
            for i=1,#ids,37 do assert(levels[i]==(ns.lootData.items[ids[i]].requiredLevel or 0),slot.." "..ids[i]) end
          end''')

    def test_places_have_names_and_old_rank_vendors_stay_out(self):
        import sys
        sys.path.insert(0, str(ROOT/'tools'))
        from pvploot import OLD_VENDORS
        for source in REF['sources'].values():
            self.assertFalse(str(source.get('zone') or '').isdigit(), source)
            if source['type'] != 'pvp':
                self.assertNotIn(source.get('npc'), OLD_VENDORS, source)
            self.assertNotIn(source.get('npc'), {230317, 230319, 230565, 230566}, source)

    def test_quest_rewards_follow_class_race_and_turn_ins(self):
        lua = LuaRuntime(unpack_returned_tuples=True)
        lua.execute('''
          ns={loot={},plain=tostring,lootData={items={[1]={id=1,name="A",slot="INVTYPE_CHEST",requiredLevel=1,sourceIDs={"q"}}},
            sources={q={id="q",item=1,type="quest",quest=7,requiredLevel=1}},bySlot={INVTYPE_CHEST={1}},enchants={}}}
          L=ns.loot; L.call=function(f,...) if f then return f(...) end end; L.version=1
          ctx={level=30,faction="Alliance",class="WARRIOR",race="Human",snapshot={slots={}}}
          L.context=function() return ctx end
          done=false
          C_QuestLog={IsQuestFlaggedCompleted=function(id) return id==7 and done end}
          function load_module(s) assert(loadstring(s))("LevelingCodex",ns) end''')
        lua.globals().load_module((ROOT/'LootCatalog.lua').read_text(encoding='utf-8'))
        lua.execute('''
          local s=ns.lootData.sources.q
          local function n() return #L.sources(1,{accessLevel=30},ctx) end
          assert(n()==1,"an open quest counts")
          s.classMask=2; assert(n()==0,"a paladin's quest isn't a warrior's")
          s.classMask=3; assert(n()==1,"one for both is"); s.classMask=nil
          s.races=2; assert(n()==0,"an orc's quest isn't a human's"); s.races=nil
          done=true; L.version=2
          assert(n()==0,"a turned-in quest can't be done again")
          assert(#L.sources(1,nil,ctx)==1,"its page still lists it")
          ctx.preview=true
          assert(n()==1,"planning another character doesn't read your quests")''')


if __name__ == '__main__':
    unittest.main()
