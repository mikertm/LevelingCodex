"""Offline guarantees for the loot catalog; no network is needed by this suite."""
import copy
import importlib.util
import json
from pathlib import Path
import unittest
from unittest.mock import patch
import sys

ROOT = Path(__file__).resolve().parents[1]


class LootDataTests(unittest.TestCase):
    def setUp(self):
        path = ROOT / 'tools' / 'lootdata.py'
        self.assertTrue(path.exists(), 'loot catalog generator is missing')
        spec = importlib.util.spec_from_file_location('lootdata', path)
        self.g = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.g)
        self.fixture = {'schema': 1, 'build': 'test', 'items': {
            '1': {'id': 1, 'name': 'Plain Sword', 'slot': 'INVTYPE_WEAPON', 'requiredLevel': 1,
                  'stats': {}, 'complete': {'stats': False, 'restrictions': True, 'effects': True},
                  'sourceIDs': ['quest:1', 'vendor:2']}}, 'sources': {
            'quest:1': {'id': 'quest:1', 'type': 'quest', 'item': 1, 'quest': 1},
            'vendor:2': {'id': 'vendor:2', 'type': 'vendor', 'item': 1, 'npc': 2}}, 'enchants': {}}

    def test_schema_unknown_is_not_zero(self):
        self.assertEqual(self.g.validate(self.fixture), [])
        self.assertNotIn('cost', self.fixture['sources']['vendor:2'])
        self.assertFalse(self.fixture['items']['1']['complete']['stats'])

    def test_multiple_sources_survive(self):
        sources = self.g.normalize_sources(list(self.fixture['sources'].values()), self.fixture['items'], {})
        self.assertEqual(set(sources), {'quest:1', 'vendor:2'})
        self.assertEqual(self.g.coverage(self.fixture)['items'], 1)

    def test_render_is_deterministic_ascii(self):
        other = copy.deepcopy(self.fixture)
        other['sources'] = dict(reversed(list(other['sources'].items())))
        self.assertEqual(self.g.render(self.fixture), self.g.render(other))
        self.g.render(other).encode('ascii')

    def test_reject_invalid_coordinates_and_missing_source(self):
        self.fixture['sources']['vendor:2'].update(map=1, x=101, y=50)
        self.assertTrue(self.g.validate(self.fixture))
        self.fixture['sources'].pop('quest:1')
        self.assertTrue(any('source' in str(e) for e in self.g.validate(self.fixture)))

    def test_reject_duplicate_sources(self):
        row = self.fixture['sources']['quest:1']
        with self.assertRaises(ValueError):
            self.g.normalize_sources([row, row], self.fixture['items'], {})

    def test_tooltip_stats_and_unmodeled_effect(self):
        tip = {'name': 'Sash', 'quality': 3, 'icon': 'inv_belt_01', 'tooltip':
               '<br>17 Armor<br>+3 Stamina<br>+3 Intellect<br>Requires Level 10'
               '<br>Equip: Increases damage and healing done by magical spells and effects by up to 4.'}
        item = self.g.parse_tooltip(5, tip, {'slot': 'INVTYPE_WAIST'})
        self.assertEqual(item['stats'], {'armor': 17, 'sta': 3, 'int': 3, 'sp': 4})
        self.assertTrue(item['complete']['stats'])
        tip['tooltip'] += '<br>Chance on hit: Increases Strength by 200 for 12 sec.'
        self.assertFalse(self.g.parse_tooltip(5, tip, {})['complete']['effects'])

    def test_conditional_attack_power_is_not_a_stat(self):
        for line in ('Equip: +36 Attack Power Vs Beasts.', 'Equip: +78 Attack Power when fighting Undead.'):
            stats = {}
            self.assertFalse(self.g.resolve_equip(line, stats), line)
            self.assertEqual(stats, {})
        stats = {}
        self.assertTrue(self.g.resolve_equip('Equip: +140 Attack Power in Cat, Bear, and Dire Bear forms only.', stats))
        self.assertEqual(stats, {'feralAp': 140})
        item = {'stats': {'ap': 72}, 'complete': {'effects': True}}
        self.assertTrue(self.g.split_conditional_ap(item, {'total': 72, 'vs': 36, 'kind': 'Beasts'}))
        self.assertEqual(item['stats'], {'ap': 36})
        self.assertFalse(item['complete']['effects'])
        self.assertFalse(self.g.split_conditional_ap(item, {'total': 72, 'vs': 36}), 'only once')

    def test_forever_identity_wins(self):
        result = self.g.parse_tooltip(1, {'name': 'Forever Name', 'tooltip': '<br>+4 Strength'},
                                      {'name': 'Old Name', 'stats': {'str': 2}})
        self.assertEqual(result['name'], 'Forever Name')
        self.assertEqual(result['stats']['str'], 4)

    def test_classic_source_is_unverified_without_evidence(self):
        sources = self.g.normalize_sources([{'id': 'world:1', 'type': 'world', 'item': 1,
                                            'evidence': 'candidate'}], self.fixture['items'], {})
        self.assertEqual(sources['world:1']['evidence'], 'candidate')

    def test_coverage_counts_unique_items(self):
        self.assertEqual(self.g.coverage(self.fixture)['items'], 1)

    def test_enchant_slots_and_proc_uncertainty(self):
        class Spells:
            def render(self, sid):
                return {'1': 'Permanently enchant a two-handed melee weapon to grant +25 Agility.',
                        '2': 'Permanently enchant boots to sometimes restore mana.'}[sid]
        enchants = self.g.build_enchants(Spells(), {
            'Enchant 2H Weapon - Agility': {'spell': 1, 'mats': [['Dust', 2]]},
            'Enchant Boots - Mana': {'spell': 2, 'mats': [['Dust', 2]]}})
        self.assertEqual(enchants['1']['stats']['agi'], 25)
        self.assertNotIn('INVTYPE_WEAPON', enchants['1']['slots'])
        self.assertFalse(enchants['2']['complete']['effects'])

    def test_update_report_includes_loot(self):
        sys.path.insert(0, str(ROOT/'tools'))
        import gamedata
        ref = json.loads((ROOT/'tools/reference/forever.json').read_text())
        rows = gamedata.full_audit(ref, 'LOOT')
        self.assertTrue(any(c=='LOOT' for c,_,_ in rows), 'loot is absent from game-data audits')

    def test_offline_checks_do_not_fetch(self):
        with patch('urllib.request.urlopen', side_effect=AssertionError('offline command fetched data')):
            self.assertFalse(self.g.validate(self.fixture))
            self.assertIn('ns.lootData', self.g.render(self.fixture))

    def test_dungeon_entrance_is_labeled(self):
        ref={'sources':{'boss':{'instance':36,'name':'Boss'}}}
        routes={'ALLIANCE':{'sections':[{'instanceID':36,'steps':[{'type':'dungeon','map':1436,'x':42,'y':72}]}]}}
        self.g.add_entrances(ref,routes)
        s=ref['sources']['boss']
        self.assertEqual((s['map'],s['x'],s['locationKind']),(1436,42,'entrance'))

    def test_closed_raids_are_flagged(self):
        g = self.g
        self.assertEqual(g.closed_raid({'type': 'boss', 'instance': 409}), 'Molten Core')
        self.assertEqual(g.closed_raid({'type': 'raidTrash', 'zone': 'Naxxramas', 'raid': True}), 'Naxxramas')
        self.assertEqual(g.closed_raid({'type': 'craft', 'materials': {'Fiery Core': 2}}), 'Molten Core')
        self.assertEqual(g.closed_raid({'type': 'quest', 'quest': 9038}), 'Naxxramas')
        self.assertEqual(g.closed_raid({'type': 'creature', 'name': 'Lord Kazzak'}), 'Lord Kazzak')
        for open_ in ({'type': 'boss', 'instance': 249}, {'type': 'boss', 'raid': True, 'zone': 'Hyjal Summit'},
                      {'type': 'quest', 'quest': 7509}, {'type': 'quest', 'quest': 8952}, {'type': 'craft'}):
            self.assertIsNone(g.closed_raid(open_))
        ref = {'sources': {'a': {'type': 'boss', 'instance': 249, 'closed': 'x'}, 'b': {'type': 'boss', 'instance': 533}}}
        self.assertEqual(g.mark_closed(ref), 1)
        self.assertNotIn('closed', ref['sources']['a'])

    def test_new_loot_is_added_once(self):
        ref = copy.deepcopy(self.fixture)
        new = {'items': {'7': {'id': 7, 'name': 'Raid Helm', 'evidence': 'new-loot', 'stats': {}, 'sourceIDs': []}},
               'sources': {'drop:x:7': {'id': 'drop:x:7', 'item': 7, 'type': 'boss', 'raid': True, 'name': 'X'},
                           'drop:x:1': {'id': 'drop:x:1', 'item': 1, 'type': 'boss', 'raid': True, 'name': 'X'}}}
        ref['access'] = {'raids': {}}
        self.g.add_new(ref, copy.deepcopy(new))
        self.g.add_new(ref, copy.deepcopy(new))
        self.assertEqual(ref['items']['7']['sourceIDs'], ['drop:x:7'])
        self.assertEqual(sorted(ref['items']['1']['sourceIDs']), ['drop:x:1', 'quest:1', 'vendor:2'])
        self.g.add_new(ref, {'items': {}, 'sources': {}})
        self.assertEqual(sorted(ref['items']['1']['sourceIDs']), ['quest:1', 'vendor:2'])

    def test_shipped_catalog_has_the_open_raids(self):
        ref = json.loads((ROOT/'tools/reference/loot.json').read_text(encoding='utf-8'))
        guide = (ROOT/'QuestRaidData.lua').read_text(encoding='utf-8')
        raids = {}
        for s in ref['sources'].values():
            if s.get('raid') and s['id'].startswith(('drop:', 'tier:')):
                raids.setdefault(s['zone'], []).append(s)
                self.assertNotIn('closed', s)
                if s['type'] == 'boss':
                    self.assertIn('"%s"' % s['name'].split(' from ')[-1], guide, 'a boss the raid guide does not name')
        self.assertEqual(sorted(raids), ['Hyjal Summit', "Onyxia's Lair", 'The Barrow Deeps'])
        self.assertEqual(sum(s['id'].startswith('tier:') for rows in raids.values() for s in rows), 108)

    def test_pvp_gear_is_what_the_vendors_sell(self):
        ref = json.loads((ROOT/'tools/reference/loot.json').read_text(encoding='utf-8'))
        items, sources = ref['items'], ref['sources']
        pvp = [s for s in sources.values() if s['type'] == 'pvp']
        self.assertEqual(sum(s['faction'] == 'Alliance' for s in pvp), 266)
        self.assertEqual(sum(s['faction'] == 'Horde' for s in pvp), 266)
        for s in pvp:
            self.assertRegex(items[str(s['item'])]['name'], '^(Premier|Greater Insignia of the) ')
            self.assertTrue(s['note'] and s['map'] in (1453, 1454))
        for item in items.values():
            if item['name'].startswith('Premier '):
                self.assertTrue(item['sourceIDs'], item['name'])
        self.assertEqual(items['18876']['sourceIDs'], [], "the original game's Grand Marshal's Claymore")

    def test_pvploot_sources(self):
        import sys
        sys.path.insert(0, str(ROOT/'tools'))
        import pvploot
        def item(key, name, slot='CHEST', text=None, sources=(), classes=None):
            r = {'text': text} if text else {'classes': classes} if classes else {}
            return {'id': key, 'name': name, 'slot': 'INVTYPE_' + slot, 'restrictions': r, 'sourceIDs': list(sources)}
        def vendor(npc, key, name):
            return {'id': 'vendor:%d:%d' % (npc, key), 'item': key, 'type': 'vendor', 'npc': npc, 'name': name}
        items = {str(i['id']): i for i in (
            item(1, "Premier Warlord's Mail Armor"), item(2, 'Premier Mail Vest', classes=['SHAMAN']),
            item(3, "Field Marshal's Plate Armor", sources=['pvp:3', 'vendor:12785:3']),
            item(4, "Sentinel's Blade", 'WEAPON', 'Requires Silverwing Sentinels - Honored', ['vendor:14753:4', 'vendor:14754:4']),
            item(5, 'Side Shield', 'SHIELD', sources=['vendor:9:5', 'creature:9:5']))}
        rows = [{'id': 'pvp:3', 'item': 3, 'type': 'pvp', 'name': 'PvP reward'}, vendor(12785, 3, 'Sergeant Major Clate'),
                vendor(14753, 4, 'Illiyana Moonblaze'), vendor(14754, 4, 'Kelm Hargunth'), vendor(9, 5, 'Bram'),
                {'id': 'creature:9:5', 'item': 5, 'type': 'creature', 'npc': 9, 'name': 'Bram'}]
        ref = {'items': items, 'sources': {s['id']: s for s in rows}}
        pvploot.apply(ref, {'Bram': 'Horde'})
        once = copy.deepcopy(ref)
        pvploot.apply(ref, {'Bram': 'Horde'})
        self.assertEqual(ref, once, 'a second run changes nothing')
        s = ref['sources']
        self.assertEqual((s['pvp:1']['faction'], s['pvp:1']['rank']), ('Horde', 13))
        self.assertIn('Premier Mail Vest', s['pvp:1']['note'])
        self.assertNotIn('rank', s['pvp:2'])
        self.assertEqual(items['3']['sourceIDs'], [])
        self.assertEqual({k: s[k]['faction'] for k in items['4']['sourceIDs'] if k.startswith('reputation')},
                         {'reputation:4': 'Alliance', 'reputation:4:889': 'Horde'})
        self.assertEqual(items['5']['sourceIDs'], ['vendor:9:5'])
        self.assertEqual(s['vendor:9:5']['faction'], 'Horde')

    def test_requirement_lines_are_read(self):
        items = {'1': {'restrictions': {'text': 'Requires Ratchet - Honored'}},
                 '2': {'restrictions': {'text': 'Requires Fishing (50)'}},
                 '3': {'restrictions': {'text': 'Requires Tailoring (300)Bloodvine Vest'}}}
        self.assertEqual(self.g.read_requirements({'items': items}), 3)
        self.assertEqual((items['1']['restrictions']['reputation'], items['1']['restrictions']['standing']), ('Ratchet', 6))
        self.assertEqual((items['2']['restrictions']['skill'], items['2']['restrictions']['skillRank']), (356, 50))
        self.assertEqual(items['3']['restrictions'], {})

    def test_low_enemies_never_leave_an_item_without_a_source(self):
        ref = {'access': {'creatures': {'7': 5}}, 'items': {
            '1': {'requiredLevel': 40, 'sourceIDs': ['a', 'b']}, '2': {'requiredLevel': 40, 'sourceIDs': ['c']}},
            'sources': {'a': {'type': 'creature', 'npc': 7}, 'b': {'type': 'vendor'}, 'c': {'type': 'creature', 'npc': 7}}}
        self.assertEqual(self.g.drop_odd_levels(ref), 1)
        self.assertEqual(ref['items']['1']['sourceIDs'], ['b'])
        self.assertEqual(ref['items']['2']['sourceIDs'], ['c'])

    def test_shipped_catalog_rules(self):
        ref = json.loads(self.g.REF.read_text(encoding='utf-8'))
        items, sources = ref['items'], ref['sources'].values()
        self.assertFalse({'288823', '288931', '289292', '289294', '289297'} & set(items), "the beta's last-day event gear isn't in the game")
        self.assertFalse([s['id'] for s in sources if s.get('npc') in (214954, 233335, 233428)])
        self.assertEqual({s.get('faction') for s in sources if s.get('instance') == 34 and s['type'] in self.g.KILLS}, {'Alliance'})
        self.assertEqual({s.get('faction') for s in sources if s['name'] == 'Thora Feathermoon'}, {'Horde'})
        self.assertEqual({s['questLevel'] for s in sources if s.get('quest') == 79536}, {35})


if __name__ == '__main__':
    unittest.main()
