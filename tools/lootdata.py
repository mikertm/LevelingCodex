"""Generate and audit the equipment catalog. Offline commands never download.

Fetch explicitly with ``fetch --build B``; build from pinned cached inputs.
``--check`` verifies generated Lua against the committed normalized reference.
"""
import argparse
import collections
import json
import math
import os
from pathlib import Path
import unicodedata
import csv
import hashlib
import html
import re
import urllib.request
import concurrent.futures
from datetime import date

ROOT = Path(__file__).resolve().parents[1]
REF = ROOT / 'tools/reference/loot.json'
NEW = ROOT / 'tools/reference/loot-new.json'
MORE = ROOT / 'tools/reference/loot-more.json'
OUT = ROOT / 'LootData.lua'
KINDS = {'quest', 'boss', 'dungeonTrash', 'raidTrash', 'creature', 'rare',
         'object', 'world', 'vendor', 'craft', 'reputation', 'pvp'}
SLOTS = {1: 'INVTYPE_HEAD', 2: 'INVTYPE_NECK', 3: 'INVTYPE_SHOULDER', 5: 'INVTYPE_CHEST',
         6: 'INVTYPE_WAIST', 7: 'INVTYPE_LEGS', 8: 'INVTYPE_FEET', 9: 'INVTYPE_WRIST',
         10: 'INVTYPE_HAND', 11: 'INVTYPE_FINGER', 12: 'INVTYPE_TRINKET',
         13: 'INVTYPE_WEAPON', 14: 'INVTYPE_SHIELD', 15: 'INVTYPE_RANGED',
         16: 'INVTYPE_CLOAK', 17: 'INVTYPE_2HWEAPON', 20: 'INVTYPE_ROBE',
         21: 'INVTYPE_WEAPONMAINHAND', 22: 'INVTYPE_WEAPONOFFHAND',
         23: 'INVTYPE_HOLDABLE', 25: 'INVTYPE_THROWN', 26: 'INVTYPE_RANGEDRIGHT',
         28: 'INVTYPE_RELIC'}


def ascii_text(text):
    return unicodedata.normalize('NFKD', str(text)).encode('ascii', 'ignore').decode()


def normalize_items(tables, build):
    """Accept normalized input rows. Client-table joins live in import_client()."""
    result = {}
    for raw in tables:
        item = dict(raw)
        key = str(int(item['id']))
        if key in result:
            raise ValueError('duplicate item ' + key)
        item.setdefault('stats', {})
        item.setdefault('complete', {'stats': False, 'restrictions': False, 'effects': False})
        item.setdefault('sourceIDs', [])
        result[key] = item
    return result


def normalize_sources(raw, items, manifest):
    result = {}
    for source in raw:
        key = source['id']
        if key in result:
            raise ValueError('duplicate source ' + key)
        if str(source['item']) not in items:
            raise ValueError('unknown source item ' + key)
        result[key] = dict(source)
    return result


def validate(ref):
    errors = []
    if ref.get('schema') != 1 or not ref.get('build'):
        errors.append('unsupported schema or missing build')
    items, sources = ref.get('items', {}), ref.get('sources', {})
    for key, it in items.items():
        if str(it.get('id')) != str(key) or not it.get('name') or not it.get('slot'):
            errors.append('invalid item identity ' + str(key))
        if not 0 <= it.get('requiredLevel', 0) <= 60:
            errors.append('invalid required level ' + str(key))
        for sid in it.get('sourceIDs', []):
            if sid not in sources or str(sources[sid].get('item')) != str(key):
                errors.append('missing/mismatched source ' + str(sid))
        for n in it.get('stats', {}).values():
            if not isinstance(n, (int, float)) or not math.isfinite(n):
                errors.append('invalid stats ' + str(key))
        if it.get('complete', {}).get('stats') and 'stats' not in it:
            errors.append('complete stats absent ' + str(key))
    for key, s in sources.items():
        if s.get('type') not in KINDS or key != s.get('id') or str(s.get('item')) not in items:
            errors.append('invalid source ' + str(key))
        if 'x' in s or 'y' in s:
            if not s.get('map') or not all(isinstance(s.get(a), (int, float)) and 0 <= s[a] <= 100 for a in ('x', 'y')):
                errors.append('invalid source coordinates ' + str(key))
        if s.get('cost', 0) < 0 or any(n < 0 for n in s.get('materials', {}).values()):
            errors.append('invalid source cost ' + str(key))
    for key, quest in ref.get('questFacts', {}).items():
        if str(quest.get('id')) != key or not quest.get('name'):
            errors.append('invalid quest identity ' + key)
        for where in quest.get('start', []) + quest.get('finish', []):
            if not where.get('name'):
                errors.append('missing quest contact ' + key)
            if 'map' in where and not all(isinstance(where.get(a), (int, float)) and 0 <= where[a] <= 100
                                          for a in ('x', 'y')):
                errors.append('invalid quest contact coordinates ' + key)
    return errors


def coverage(ref):
    items = ref['items']
    return {'items': len(items), 'sources': len(ref['sources']),
            'missingStats': sum(not i.get('complete', {}).get('stats') for i in items.values()),
            'unknownRestrictions': sum(not i.get('complete', {}).get('restrictions') for i in items.values()),
            'unmodeledEffects': sum(not i.get('complete', {}).get('effects') for i in items.values()),
            'bySlot': dict(collections.Counter(i['slot'] for i in items.values())),
            'bySource': dict(collections.Counter(s['type'] for s in ref['sources'].values())),
            'missingLocations': sum('map' not in s for s in ref['sources'].values()),
            'matrix': coverage_matrix(ref)}


def coverage_matrix(ref):
    classes={'WARRIOR':1,'PALADIN':2,'HUNTER':3,'ROGUE':4,'PRIEST':5,'SHAMAN':7,'MAGE':8,'WARLOCK':9,'DRUID':11}
    matrix={}
    for cls,bit in classes.items():
        for faction in ('Alliance','Horde'):
            bands={str(start):collections.Counter() for start in (1,11,21,31,41,51)}
            for item in ref['items'].values():
                restrictions=item.get('restrictions',{})
                if restrictions.get('classes') and cls not in restrictions['classes']:
                    continue
                if restrictions.get('classMask') and not restrictions['classMask'] & (1 << (bit-1)):
                    continue
                sources=[ref['sources'][sid] for sid in item.get('sourceIDs',[]) if sid in ref['sources']]
                if sources and all(s.get('faction') not in (None,'All',faction) for s in sources):
                    continue
                lvl=max(1,item.get('requiredLevel',1))
                band=str(((lvl-1)//10)*10+1)
                if band in bands:
                    bands[band][item['slot']]+=1
            matrix[cls+'/'+faction]={key:dict(value) for key,value in bands.items()}
    return matrix


def build_enchants(spells, recipes):
    body={'Boots':['INVTYPE_FEET'],'Bracer':['INVTYPE_WRIST'],'Chest':['INVTYPE_CHEST','INVTYPE_ROBE'],
          'Cloak':['INVTYPE_CLOAK'],'Gloves':['INVTYPE_HAND'],'Shield':['INVTYPE_SHIELD'],
          '2H Weapon':['INVTYPE_2HWEAPON'],'Weapon':['INVTYPE_WEAPON','INVTYPE_WEAPONMAINHAND','INVTYPE_WEAPONOFFHAND','INVTYPE_2HWEAPON']}
    out={}
    for name,r in sorted(recipes.items()):
        m=re.match(r'Enchant (.+?) - ',name)
        if not m or m[1] not in body:
            continue
        desc=spells.render(str(r['spell']))
        stats={}
        conditional=bool(re.search(r'when|sometimes|chance|often|\$|\{',desc,re.I))
        if not conditional:
            for label,key in STAT_NAMES.items():
                match=re.search(r'\+?(\d+) (?:to )?'+label+r'\b',desc,re.I) or re.search(label+r' by (\d+)\b',desc,re.I)
                if match:
                    stats[key]=int(match[1])
            match=re.search(r'(?:spell power|spell damage).*?(\d+)',desc,re.I)
            if match:
                stats['sp']=int(match[1])
            match=re.search(r'(\d+) (?:to all stats|to all attributes|all stats)',desc,re.I)
            if match:
                for k in ('str','agi','sta','int','spi'): stats[k]=int(match[1])
        known=bool(stats) and not conditional
        out[str(r['spell'])]={'id':r['spell'],'name':ascii_text(name),'slots':{s:True for s in body[m[1]]},
            'stats':stats,'complete':{'stats':True,'effects':known,'restrictions':True},
            'recipe':r['spell'],'materials':dict(r.get('mats',[])), 'plan':r.get('plan'),
            'profession':'ENCHANTING','requiredSkill':r.get('min',0),'source':'Client recipe; ask an enchanter or use the profession guide'}
    return out


def lua(value):
    if value is None:
        return 'nil'
    if isinstance(value, bool):
        return 'true' if value else 'false'
    if isinstance(value, str):
        return json.dumps(ascii_text(value), ensure_ascii=True)
    if isinstance(value, (float, int)):
        if not math.isfinite(value):
            raise ValueError('nonfinite Lua number')
        return str(value)
    if isinstance(value, list):
        return '{' + ','.join(lua(v) for v in value) + '}'
    return '{' + ','.join('[' + (str(int(k)) if str(k).isdigit() else lua(k)) + ']=' + lua(v)
                          for k, v in sorted(value.items(), key=lambda kv: str(kv[0]))) + '}'


LUA_WORDS = set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split())
PACKED = ('items', 'sources', 'questFacts')
# Records per packed chunk, and how many unpacked chunks a table keeps (past it they are let go).
PACK_CHUNK = {'items': 15, 'sources': 30, 'questFacts': 50}
PACK_KEEP = {'items': 330, 'sources': 530, 'questFacts': 60}
UNPACK_LUA = """local packed
do
  local env, loadstring, setfenv, setmetatable = {}, loadstring, setfenv, setmetatable
  -- Records stay text in chunks until something asks for one: 50,000 tables of static data
  -- were 55 MB that every garbage collection had to walk. A chunk is a gear slot's items
  -- (or their sources) in order, so walking a slot unpacks only that slot.
  packed = function(list, keep)
    local chunkOf, kept, open, n = {}, {}, {}, 0
    local t = { wipes = 0, made = 0 }
    for c, entry in ipairs(list) do
      for _, k in ipairs(entry[1]) do chunkOf[k] = c end
    end
    local function unpackChunk(c)
      local f = loadstring("return " .. list[c][2])
      if not f then return end
      setfenv(f, env)
      local ok, recs = pcall(f)
      if not ok or type(recs) ~= "table" then return end
      if n >= keep then kept, open, n = {}, {}, 0; t.wipes = t.wipes + 1 end
      for k, v in pairs(recs) do kept[k] = v end
      open[c] = true; n = n + 1; t.made = t.made + 1
      t.lastAt = GetTime and GetTime() or 0
    end
    -- let every unpacked chunk go (the Loot Codex calls it a while after the catalog was last read)
    function t.release()
      if n > 0 then kept, open, n = {}, {}, 0; t.wipes = t.wipes + 1 end
    end
    -- true while k's record is still packed (reading it costs an unpacking)
    function t.packed(k)
      local c = chunkOf[k]
      return c ~= nil and not open[c]
    end
    function t.has(k) return chunkOf[k] ~= nil end
    function t.stats() return n, t.made, t.wipes end
    return setmetatable(t, { __index = function(_, k)
      local v = kept[k]
      if v ~= nil then return v end
      local c = chunkOf[k]
      if not c or open[c] then return nil end
      unpackChunk(c)
      return kept[k]
    end })
  end
end"""


def lua_packed(value):
    """Like lua(), with bare names for identifier keys (smaller strings to keep)."""
    if isinstance(value, list):
        return '{' + ','.join(lua_packed(v) for v in value) + '}'
    if isinstance(value, dict):
        parts = []
        for k, v in sorted(value.items(), key=lambda kv: str(kv[0])):
            k = str(k)
            if k.isdigit():
                key = '[' + str(int(k)) + ']'
            elif re.match(r'^[A-Za-z_][A-Za-z0-9_]*$', k) and k not in LUA_WORDS:
                key = k
            else:
                key = '[' + lua(k) + ']'
            parts.append(key + '=' + lua_packed(v))
        return '{' + ','.join(parts) + '}'
    return lua(value)


def lua_key(key):
    return str(int(key)) if str(key).isdigit() else lua(key)


def packed_order(ref):
    """Items by gear slot then ID, sources in their items' order, quest facts by ID."""
    items = sorted(ref['items'], key=lambda k: (ref['items'][k]['slot'], int(k)))
    sources, seen = [], set()
    for key in items:
        for sid in ref['items'][key].get('sourceIDs') or []:
            if sid in ref['sources'] and sid not in seen:
                seen.add(sid)
                sources.append(sid)
    sources += sorted(k for k in ref['sources'] if k not in seen)
    quest = sorted(ref.get('questFacts') or {}, key=lambda k: int(k) if str(k).isdigit() else 0)
    return {'items': items, 'sources': sources, 'questFacts': quest}


def long_string(text):
    if ']==]' in text or '\n' in text:
        raise ValueError('packed record cannot be a long string')
    return '[==[' + text + ']==]'


def render(ref):
    errors = validate(ref)
    if errors:
        raise ValueError('; '.join(errors[:10]))
    data = {k: ref[k] for k in ('schema', 'build', 'items', 'sources', 'enchants')}
    if ref.get('questFacts'):
        data['questFacts'] = ref['questFacts']
    if ref.get('access'):
        data['access'] = ref['access']
    data['coverage'] = coverage(ref)
    indexes = {k: collections.defaultdict(list) for k in ('bySlot', 'bySource', 'byCreature')}
    for key, item in sorted(ref['items'].items(), key=lambda kv: int(kv[0])):
        indexes['bySlot'][item['slot']].append(int(key))
    for key, source in sorted(ref['sources'].items()):
        indexes['bySource'][source['type']].append(key)
        if source.get('npc'):
            indexes['byCreature'][source['npc']].append(key)
    data.update(indexes)
    data['itemIDs'] = sorted(int(k) for k in ref['items'])
    # The level each of a slot's items asks for, in bySlot's order: the best-picks search passes over
    # what you can't wear yet without unpacking it.
    data['bySlotLevel'] = {slot: [int(ref['items'][str(i)].get('requiredLevel') or 0) for i in ids]
                           for slot, ids in indexes['bySlot'].items()}
    data['greyIDs'] = sorted(int(k) for k, i in ref['items'].items() if i.get('quality') == 0)
    asked = {i['restrictions']['reputation'] for i in ref['items'].values() if (i.get('restrictions') or {}).get('reputation')}
    data['factions'] = {name: FACTIONS.get(name, 0) for name in sorted(asked)}
    lines = ['-- Generated by tools/lootdata.py; do not edit.', 'local _, ns = ...', UNPACK_LUA,
             'ns.lootData = {}']
    order = packed_order(ref)
    for k, v in data.items():
        if k in PACKED:
            # One chunk per line: its keys, then its records as Lua text.
            lines.append('ns.lootData.' + k + ' = packed({')
            keys = [key for key in order[k] if key in v]
            size = PACK_CHUNK[k]
            for i in range(0, len(keys), size):
                part = keys[i:i + size]
                ids = ','.join(lua_key(key) for key in part)
                body = ','.join('[' + lua_key(key) + ']=' + lua_packed(v[key]) for key in part)
                lines.append('{{' + ids + '},' + long_string('{' + body + '}') + '},')
            lines.append('}, ' + str(PACK_KEEP[k]) + ')')
        elif isinstance(v, dict):
            # One record per line keeps large generated diffs reviewable.
            lines.append('ns.lootData.' + k + ' = {')
            for a, b in sorted(v.items(), key=lambda kv: str(kv[0])):
                lines.append('[' + lua_key(a) + ']=' + lua(b) + ',')
            lines.append('}')
        else:
            lines.append('ns.lootData.' + k + ' = ' + lua(v))
    return '\n'.join(lines) + '\n'


def atomic_write(path, text):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    temp = path.with_suffix(path.suffix + '.part')
    temp.write_text(text, encoding='utf-8', newline='\n')
    os.replace(temp, path)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('command', nargs='?', choices=['fetch', 'build', 'audit', 'coverage', 'resolve', 'clientstats'])
    p.add_argument('--check', action='store_true')
    p.add_argument('--build')
    p.add_argument('--cache', type=Path)
    p.add_argument('--output', type=Path)
    args = p.parse_args()
    if args.command in ('fetch', 'build'):
        return build_command(args)
    if not REF.exists():
        p.error('missing committed loot reference; run build from pinned cached inputs')
    ref = json.loads(REF.read_text(encoding='utf-8'))
    if args.command == 'clientstats':
        # --cache DIR holds the build's ItemSparse.csv.
        for stat, ids in sorted(fill_client_stats(ref, read_csv(args.cache, 'ItemSparse')).items()):
            print(stat, len(ids), ids[:8])
        atomic_write(REF, json.dumps(ref, sort_keys=True, separators=(',', ':')) + '\n')
        atomic_write(OUT, render(ref))
    if args.command == 'resolve':
        add_new(ref, json.loads(NEW.read_text(encoding='utf-8')))
        add_more(ref, json.loads(MORE.read_text(encoding='utf-8')))
        n = resolve_reference(ref)
        rules = json.loads((ROOT/'tools/reference/loot-overrides.json').read_text(encoding='utf-8'))
        n += sum(split_conditional_ap(ref['items'][k], r)
                 for k, r in rules.get('conditionalAP', {}).items() if k in ref['items'])
        n += drop_sources(ref, rules.get('unobtainable', []))
        print('drops from far too low enemies:', drop_odd_levels(ref))
        for key, patch in rules.get('items', {}).items():
            ref['items'][key].update(patch)
        print('requirements read:', read_requirements(ref))
        import pvploot
        print('PvP, reputation and vendors:', pvploot.apply(ref))
        print('closed raid sources:', mark_closed(ref))
        atomic_write(REF, json.dumps(ref, sort_keys=True, separators=(',', ':')) + '\n')
        atomic_write(OUT, render(ref))
        print('resolved', n, 'effect lines')
    errors = validate(ref)
    if args.check:
        errors += [] if OUT.exists() and OUT.read_text(encoding='utf-8') == render(ref) else ['LootData.lua is stale']
    if args.command == 'coverage':
        text = json.dumps(coverage(ref), indent=2, sort_keys=True) + '\n'
        if args.output:
            atomic_write(args.output, text)
        else:
            print(text)
    for e in errors:
        print('ERROR:', e)
    print('loot audit: %d errors, %d items' % (len(errors), len(ref['items'])))
    return bool(errors)


def split_conditional_ap(item, rule):
    """Move attack power that only counts against one kind of enemy (or in druid forms) out of
    the item's stats. Only while the stored total is the one the rule was written for."""
    stats = item['stats']
    if stats.get('ap') != rule['total']:
        return False
    if rule.get('forms'):
        stats['feralAp'] = rule['forms']
        extra = rule['forms']
    else:
        extra = rule['vs']
        line = 'Equip: +%d Attack Power against %s.' % (extra, rule.get('kind', 'one kind of enemy'))
        item.setdefault('warnings', []).append(line)
        item['complete']['effects'] = False
    left = rule['total'] - extra
    if left:
        stats['ap'] = left
    else:
        del stats['ap']
    return True


def drop_sources(ref, ids):
    """Items the client's tables name but no player can get (its own test items): no sources,
    so the catalog never lists or recommends them."""
    n = 0
    for key in ids:
        item = ref['items'].get(str(key))
        for source in item['sourceIDs'] if item else []:
            ref['sources'].pop(source, None)
            n += 1
        if item:
            item['sourceIDs'] = []
    return n


# A drop recorded from an enemy this many levels too low for the item is a misread (or a player who
# looted the item elsewhere): it would offer level 30 gear to a level 15.
ODD_LEVELS = 11


def drop_odd_levels(ref):
    """Drops from ordinary enemies far below the item's level, while something else gives it."""
    levels, n = ref.get('access', {}).get('creatures', {}), 0
    for item in ref['items'].values():
        need = max(item.get('requiredLevel') or 0, (item.get('level') or 0) - 6)
        odd = [s for s in item['sourceIDs'] if s in ref['sources']
               and ref['sources'][s]['type'] in ('creature', 'rare', 'dungeonTrash')
               and 0 < levels.get(str(ref['sources'][s].get('npc')), 0) < min(need, 60) - ODD_LEVELS]
        if odd and len(odd) < len(item['sourceIDs']):
            item['sourceIDs'] = [s for s in item['sourceIDs'] if s not in odd]
            for key in odd:
                del ref['sources'][key]
            n += len(odd)
    return n


def apply_overrides(ref, overrides):
    drop_sources(ref, overrides.get('unobtainable', []))
    for key, rule in overrides.get('conditionalAP', {}).items():
        if key in ref['items']:
            split_conditional_ap(ref['items'][key], rule)
    for key, patch in overrides.get('items', {}).items():
        ref['items'][key].update(patch)
    for key, patch in overrides.get('sources', {}).items():
        source = ref['sources'].setdefault(key, {'id': key})
        source.update(patch)
        sources = ref['items'][str(source['item'])]['sourceIDs']
        if key not in sources:
            sources.append(key)


def build_command(args):
    cache = ROOT / 'tools/.cache/loot' / (args.build or json.loads((ROOT/'tools/reference/forever.json').read_text())['build'])
    if args.command == 'fetch':
        fetch_catalog(args, cache)
        return 0
    base = cache / 'base.json'
    if not base.exists():
        raise SystemExit('missing pinned cached inputs: run fetch --build BUILD first')
    ref = json.loads(base.read_text(encoding='utf-8'))
    excluded = []
    for key, item in list(ref['items'].items()):
        path = cache / 'tips' / (key + '.json')
        if not path.exists():
            continue
        tip = json.loads(path.read_text(encoding='utf-8'))
        if tip.get('error') or not tip.get('name'):
            excluded.append({'id': key, 'reason': 'tooltip unavailable'})
            continue
        ref['items'][key] = parse_tooltip(int(key), tip, item)
        if ref['items'][key].get('requiredLevel', 0) > 60:
            del ref['items'][key]
            excluded.append({'id': key, 'reason': 'requires level above 60'})
    ref['sources'] = {k: v for k, v in ref['sources'].items() if str(v['item']) in ref['items']}
    for item in ref['items'].values():
        item['sourceIDs'] = [k for k in item.get('sourceIDs', []) if k in ref['sources']]
    from gamedata import load_lua_global
    from questroute import ROUTES
    routes = load_lua_global(ROUTES, 'LevelingCodexQuests')
    add_entrances(ref, routes)
    add_new(ref, json.loads(NEW.read_text(encoding='utf-8')))
    add_more(ref, json.loads(MORE.read_text(encoding='utf-8')))
    overrides = ROOT/'tools/reference/loot-overrides.json'
    if overrides.exists():
        apply_overrides(ref, json.loads(overrides.read_text(encoding='utf-8')))
    import pvploot
    pvploot.apply(ref)
    add_access_levels(ref, routes)
    mark_closed(ref)
    errors = validate(ref)
    if errors:
        raise SystemExit('\n'.join(errors[:20]))
    atomic_write(REF, json.dumps(ref, sort_keys=True, separators=(',', ':')) + '\n')
    atomic_write(OUT, render(ref))
    manifest = json.loads((cache/'manifest.json').read_text(encoding='utf-8'))
    manifest['excluded'] = excluded
    manifest['coverage'] = coverage(ref)
    atomic_write(ROOT/'tools/reference/loot-manifest.json', json.dumps(manifest, indent=2, sort_keys=True)+'\n')
    print('built', len(ref['items']), 'items,', len(ref['sources']), 'sources')
    return 0


def add_new(ref, new):
    """Put tools/newloot.py's items and sources in; replaces what an earlier run added."""
    old = {k for k in ref['sources'] if k.startswith(('drop:', 'tier:'))}
    # Onyxia's few database drops carry no raid; her full table replaces them.
    old |= {k for k in ref['sources'] if k.startswith('creature:10184:')}
    for key in old:
        del ref['sources'][key]
    for key, item in list(ref['items'].items()):
        if item.get('evidence') == 'new-loot' and key not in new['items']:
            del ref['items'][key]
        else:
            item['sourceIDs'] = [s for s in item['sourceIDs'] if s not in old]
    for key, item in new['items'].items():
        ref['items'][key] = dict(item, sourceIDs=[])
    for key, source in sorted(new['sources'].items()):
        ref['sources'][key] = source
        ref['items'][str(source['item'])]['sourceIDs'].append(key)
        if source.get('raid') and source.get('instance') and 'access' in ref:
            ref['access']['raids'][str(source['instance'])] = True


def name_blackrock_depths(ref):
    """The database files Blackrock Depths' spawns under area 1585, which the client's area table
    lacks: its drops were plain creature drops with a number for a zone and no dungeon."""
    forever = json.loads((ROOT/'tools/reference/forever.json').read_text(encoding='utf-8'))
    bosses = {name for _, name in forever['quests']['instances']['230']['encounters']}
    for source in ref['sources'].values():
        if source.get('zone') != '1585':
            continue
        source['zone'] = 'Blackrock Depths'
        if source['type'] in ('creature', 'rare', 'object'):
            source.update(type='boss' if source['name'] in bosses else 'dungeonTrash',
                          instance=230, dungeon='Blackrock Depths')


def split_sides(ref):
    """A quest each faction takes from its own giver gets a source a side, so nobody is sent to the other one."""
    for key in [k for k, s in ref['sources'].items() if s.get('split')]:
        source = ref['sources'].pop(key)
        item = ref['items'][str(source['item'])]
        item['sourceIDs'] = [s for s in item['sourceIDs'] if s != key]
    zones = {}
    for source in ref['sources'].values():
        if source.get('map') and source.get('zone') and not source.get('locationKind'):
            count = zones.setdefault(source['map'], {})
            count[source['zone']] = count.get(source['zone'], 0) + 1
    for source in list(ref['sources'].values()):
        starts = ref.get('questFacts', {}).get(str(source.get('quest')), {}).get('start') or []
        sides = {s['faction']: s for s in starts if s.get('faction')}
        mine = [side for side, s in sides.items() if s['name'] == source.get('giverName')]
        if source['type'] != 'quest' or len(mine) != 1 or len(sides) != len(starts) or source.get('faction') not in (None, mine[0]):
            continue
        source['faction'] = mine[0]
        for side, start in sides.items():
            if side == mine[0] or not source.get('added') and any(
                    s.get('faction') == side and s.get('item') == source['item'] and s.get('quest') == source['quest']
                    for s in ref['sources'].values()):
                continue
            other = dict({k: v for k, v in source.items() if k not in ('giver', 'map', 'x', 'y', 'zone')},
                         id='%s:%s' % (source['id'], side.lower()), faction=side, giverName=start['name'], split=True)
            other.update({k: start[k] for k in ('map', 'x', 'y') if k in start})
            names = zones.get(start.get('map')) or {start.get('zone'): 1}
            other['zone'] = max(names, key=names.get)
            ref['sources'][other['id']] = other
            ref['items'][str(source['item'])]['sourceIDs'].append(other['id'])


# What the makers left in the tables: nobody can have one.
# The beta's last-day event: level 1 copies of raid gear the live game doesn't have.
EVENT_ITEMS = {*range(288823, 288932), 289292, *range(289294, 289298), 289303}
LEFTOVERS = re.compile(r'deprecated|\(test\)|^test |\btest item\b|^monster - |^\[?ph\]|^unused |\(old\)', re.I)


KILLS = ('creature', 'rare', 'boss', 'dungeonTrash', 'raidTrash')
# The Stockade stands inside Stormwind.
ONE_SIDE = {34: 'Alliance'}


def add_more(ref, more):
    """Put tools/lootsources.py's items, sources and quest limits in; replaces what an earlier run added."""
    old = {k for k, s in ref['sources'].items() if s.get('added') == 'more'}
    for key in old:
        del ref['sources'][key]
    for key, item in list(ref['items'].items()):
        if item.get('evidence') == 'more-loot':
            del ref['items'][key]
        else:
            item['sourceIDs'] = [s for s in item['sourceIDs'] if s not in old]
    for key, item in more['items'].items():
        ref['items'][key] = dict(item, sourceIDs=[])
    for key in [k for k, s in ref['sources'].items() if str(s['item']) not in ref['items']]:
        del ref['sources'][key]
    for key, patch in more['fresh'].items():
        # A newer reading of the item's own tooltip replaces the older one whole.
        item = ref['items'].get(key)
        if item and item.get('evidence') != 'new-loot':
            item.update(json.loads(json.dumps(patch)))
    for key, source in sorted(more['sources'].items()):
        item = ref['items'].get(str(source['item']))
        if item and key not in ref['sources']:
            ref['sources'][key] = dict(source)
            item['sourceIDs'].append(key)
    for id_ in more.get('unique', []):
        if str(id_) in ref['items']:
            ref['items'][str(id_)].setdefault('restrictions', {}).setdefault('unique', str(id_))
    for key in [k for k, item in ref['items'].items() if not item['sourceIDs'] and LEFTOVERS.search(item['name'])]:
        del ref['items'][key]
    for key in [k for k in ref['items'] if int(k) in EVENT_ITEMS]:
        for source in ref['items'].pop(key)['sourceIDs']:
            if ref['sources'][source].get('item') == int(key):
                del ref['sources'][source]
    name_blackrock_depths(ref)
    entrances = {s['instance']: s for s in ref['sources'].values()
                 if s.get('instance') and s.get('locationKind') == 'entrance'}
    for source in ref['sources'].values():
        for field in ('races', 'classMask', 'questLevel', 'startItem'):
            if source.get('quest'):
                source.pop(field, None)
        source.update(more['questLimits'].get(str(source.get('quest')), {}))
        if source.get('added') == 'more' and source.get('quest'):
            source.update({k: v for k, v in more['sources'][source['id']].items() if k in ('races', 'classMask')})
        if source['type'] in KILLS:
            source.pop('faction', None)
            side = more.get('killable', {}).get(source['name']) or ONE_SIDE.get(source.get('instance'))
            if side:
                source['faction'] = side
        door = entrances.get(source.get('instance'))
        if door and not source.get('map'):
            source.update({k: door[k] for k in ('map', 'x', 'y', 'locationKind', 'locationEvidence')})
    for key, fact in more['questFacts'].items():
        ref.setdefault('questFacts', {}).setdefault(key, dict(fact, added=True))
    if 'access' in ref:
        for key, level in more['creatures'].items():
            ref['access']['creatures'].setdefault(key, level)
    else:
        for key, level in more['creatures'].items():
            ref.setdefault('sourceCreatureLevels', {}).setdefault(key, level)
    split_sides(ref)


# Raids of the original game that aren't open on Forever (checked 2026-12-23): Molten Core, Blackwing
# Lair, Zul'Gurub, both Ahn'Qiraj raids, Naxxramas. When one opens, take it out of here and run `resolve`.
CLOSED_RAIDS = {409: 'Molten Core', 469: 'Blackwing Lair', 309: "Zul'Gurub", 509: "Ruins of Ahn'Qiraj",
                531: "Temple of Ahn'Qiraj", 533: 'Naxxramas'}
CLOSED_ZONES = {"Ahn'Qiraj": 531, 'Blackwing Lair': 469, 'Molten Core': 409, "Zul'Gurub": 309, 'Naxxramas': 533}
# Raid enemies the database gives no place for.
CLOSED_NPCS = {'Flamewaker Elite': 409, 'Flamewaker Healer': 409, 'Ragnaros': 409, 'Ouro': 531, 'Sapphiron': 533,
               "Gahz'ranka": 309, "Gri'lek": 309, "Hazza'rah": 309, 'High Priestess Arlokk': 309, 'Renataki': 309,
               'Wushoolay': 309, 'Runed Demonic Blade': 533}
# World bosses that aren't in the game yet (none are, December 2026).
CLOSED_BOSSES = {'Lord Kazzak', 'Azuregos', 'Ysondre', 'Lethon', 'Emeriss', 'Taerar'}
# Materials only those raids give.
CLOSED_MATERIALS = {'Fiery Core': 409, 'Lava Core': 409, 'Core Leather': 409, 'Sulfuron Ingot': 409,
                    'Blood of the Mountain': 409, 'Brilliant Chromatic Scale': 469, 'Bloodvine': 309,
                    'Primal Bat Leather': 309, 'Primal Tiger Leather': 309, 'Large Obsidian Shard': 509,
                    'Small Obsidian Shard': 509, 'Frozen Rune': 533}
# Quests that ask for one of their drops: (first quest, last quest, raid).
CLOSED_QUESTS = ((7782, 7784, 469), (7786, 7787, 409), (8041, 8148, 309), (8183, 8183, 309), (8201, 8201, 309),
                 (8447, 8447, 469), (8556, 8558, 509), (8579, 8579, 531), (8620, 8620, 469), (8689, 8712, 509), (8728, 8736, 469),
                 (8745, 8745, 531), (8747, 8766, 531), (8789, 8791, 531), (8801, 8802, 531), (9034, 9120, 533),
                 (9229, 9246, 533), (9250, 9271, 533))


def closed_raid(source):
    """The raid or world boss a source needs that isn't in the game yet, or None."""
    if source.get('type') in ('creature', 'rare', 'boss') and source.get('name') in CLOSED_BOSSES:
        return source['name']
    raid = source.get('instance') if source.get('type') in ('boss', 'raidTrash') else None
    if raid not in CLOSED_RAIDS:
        raid = CLOSED_ZONES.get(source.get('zone')) if source.get('type') != 'boss' else None
    if not raid and source.get('type') in ('creature', 'object'):
        raid = CLOSED_NPCS.get(source.get('name'))
    if not raid and source.get('type') == 'craft':
        raid = next((CLOSED_MATERIALS[m] for m in sorted(source.get('materials', {})) if m in CLOSED_MATERIALS), None)
    if not raid and source.get('type') == 'quest':
        raid = next((r for low, high, r in CLOSED_QUESTS if low <= source['quest'] <= high), None)
    if not raid and source.get('reputation') == 910:  # Brood of Nozdormu
        raid = 531
    return CLOSED_RAIDS.get(raid)


def mark_closed(ref):
    """Flag the sources that need a raid that isn't open: the catalog doesn't suggest them."""
    n = 0
    for source in ref['sources'].values():
        source.pop('closed', None)
        raid = closed_raid(source)
        if raid:
            source['closed'] = raid
            n += 1
    return n


def dungeon_entrances(routes):
    entrances={}
    for faction in ('ALLIANCE','HORDE'):
        for section in routes.get(faction,{}).get('sections',[]):
            instance=section.get('instanceID')
            if not instance:
                continue
            for step in section.get('steps',[]):
                if step.get('type')=='dungeon' and all(step.get(k) is not None for k in ('map','x','y')):
                    entrances.setdefault(instance, {'map':step['map'],'x':step['x'],'y':step['y'],
                                                   'locationKind':'entrance','locationEvidence':'Codex dungeon route'})
                    break
    return entrances


def add_entrances(ref, routes):
    entrances = dungeon_entrances(routes)
    for s in ref['sources'].values():
        if not s.get('map') and s.get('instance') in entrances:
            s.update(entrances[s['instance']])


def source_creature_levels(sources, npcs):
    from questfacts import record
    ids = {s['npc'] for s in sources.values() if s.get('npc')}
    levels = {}
    for id_ in ids:
        level = record(npcs, id_).get('minLevel')
        if type(level) is int and level > 0:
            levels[str(id_)] = level
    return levels


def add_access_levels(ref, routes):
    # Dungeon starts come from the guide's leveling bands. Wing-less sources use the lowest
    # guide start alongside the named encounter's level when that level is known.
    instances, zones = {}, {}
    for faction in ('ALLIANCE', 'HORDE'):
        for section in routes[faction]['sections']:
            instance, zone = section.get('instanceID'), section.get('zone')
            start = section['levels'][0]
            if instance:
                key = str(instance)
                instances[key] = min(start, instances.get(key, start))
            elif zone and section.get('category') != 'dungeon':
                key = str(zone)
                zones[key] = min(start, zones.get(key, start))
    raids = {str(s['instance']): True for s in ref['sources'].values()
             if s.get('instance') and (s['type'] == 'raidTrash' or s.get('raid'))}
    ref['access'] = {'creatures': ref.pop('sourceCreatureLevels', {}), 'instances': instances,
                     'zones': zones, 'raids': raids}


STAT_NAMES = {'Strength': 'str', 'Agility': 'agi', 'Stamina': 'sta', 'Intellect': 'int',
              'Spirit': 'spi', 'Armor': 'armor', 'Attack Power': 'ap', 'Health': 'health', 'Mana': 'mana'}

NUM = r'(\d+(?:\.\d+)?)'
# Equip lines that are plain stats. Forever writes percentages with a decimal ("1.0%") and
# spell power as "healing done by up to X and damage done by up to Y".
# A bonus against one kind of enemy ("+36 Attack Power Vs Beasts") or in one place is no gear stat.
CONDITIONAL = re.compile(r'\b(?:vs\.?|when fighting|against)\s+[A-Z]|\bin (?:Forest|Cavernous|Underground|Snowy|Swamp|Wasteland|Mountainous|Haunted|Grassland)\b', re.I)
EQUIP_PATTERNS = [
    (r'\+\s*(\d+) Attack Power in Cat, Bear', ('feralAp',)),
    (r'Increases attack power by (\d+) in Cat, Bear', ('feralAp',)),
    (r'Increases spell damage and healing by up to (\d+)\.(?:$| Grants an additional)', ('sp',)),
    (r'Improves your chance to get a critical strike with melee and ranged attacks by ' + NUM + '%', ('crit',)),
    (r'Increases healing done by up to (\d+) and damage done by up to (\d+)', ('heal', 'sp')),
    (r'Increases damage and healing done by magical spells and effects by up to (\d+)', ('sp',)),
    (r'Increases healing done by (?:magical )?spells and effects by up to (\d+)', ('heal',)),
    (r'Increases damage done by magical spells and effects by up to (\d+)', ('sp',)),
    (r'Increases your spell damage by up to (\d+)', ('sp',)),
    (r'\+\s*(\d+) Block Value', ('blockValue',)),
    (r'\+\s*(\d+) Ranged Attack Power', ('rap',)),
    (r'\+\s*(\d+) Attack Power', ('ap',)),
    (r'Increases attack power by (\d+)', ('ap',)),
    (r'Increases ranged attack power by (\d+)', ('rap',)),
    (r'Restores \+?(\d+) mana per 5 sec', ('mp5',)),
    (r'Restores \+?(\d+) health per 5 sec', ('hp5',)),
    (r'Improves your chance to hit with spells by ' + NUM + '%', ('spellHit',)),
    (r'Improves your chance to get a critical strike with spells by ' + NUM + '%', ('spellCrit',)),
    (r'Improves your chance to hit with ranged weapons by ' + NUM + '%', ('hit',)),
    (r'Improves your chance to hit by ' + NUM + '%', ('hit',)),
    (r'Improves your chance to get a critical strike by ' + NUM + '%', ('crit',)),
    (r'Reduces chance to be Dodged or Parried by ' + NUM + '%', ('hit',)),
    (r'Increases your chance to Dodge an attack by ' + NUM + '%', ('dodge',)),
    (r'Increases your chance to Parry an attack by ' + NUM + '%', ('parry',)),
    (r'Increases your chance to Block attacks with a shield by ' + NUM + '%', ('block',)),
    (r'Increases the block value of your shield by (\d+)', ('blockValue',)),
    (r'Increased Defense \+(\d+)', ('defense',)),
    (r'Your spells pierce (\d+) Magical Resistance', ('spellPen',)),
    (r'\+(\d+) Weapon Damage', ('weaponDmg',)),
]
SCHOOL = r'Increases damage done by (Arcane|Fire|Frost|Nature|Shadow|Holy) spells and effects by up to (\d+)'


def resolve_equip(line, stats):
    """Add an Equip line's stats; False when it is an effect the scores don't model."""
    if CONDITIONAL.search(line.split('. ')[0]):
        return False
    for pat, keys in EQUIP_PATTERNS:
        m = re.search(pat, line, flags=re.I)
        if m:
            for key, value in zip(keys, m.groups()):
                n = float(value)
                stats[key] = round(stats.get(key, 0) + (int(n) if n.is_integer() else n), 2)
            return True
    school = re.search(SCHOOL, line)
    if school:
        stats['sp' + school[1]] = stats.get('sp' + school[1], 0) + int(school[2])
        return True
    return False


def resolve_reference(ref):
    """Re-read the unresolved effect lines already in the reference (offline)."""
    changed = 0
    for item in ref['items'].values():
        left = []
        for line in item.get('warnings', []):
            if line.startswith('Equip:') and resolve_equip(line, item.setdefault('stats', {})):
                changed += 1
            else:
                left.append(line)
        item['warnings'] = left
        if not left and item.get('complete', {}).get('stats'):
            item['complete']['effects'] = True
    return changed


# Factions whose ID is known; the others are looked up by name in the reputation list.
FACTIONS = {'Ratchet': 470, 'Booty Bay': 21, 'Gadgetzan': 369, 'Everlook': 577, 'Brood of Nozdormu': 910,
            'Timbermaw Hold': 576, 'Silverwing Sentinels': 890, 'Warsong Outriders': 889, 'The League of Arathor': 509,
            'The Defilers': 510, 'Stormpike Guard': 730, 'Frostwolf Clan': 729, 'Theramore Expeditionary Force': 2799,
            'Darkspear Raiders': 2798}
STANDINGS = ('Hated', 'Hostile', 'Unfriendly', 'Neutral', 'Friendly', 'Honored', 'Revered', 'Exalted')
SKILLS = {'Fishing': 356, 'Mining': 186, 'Engineering': 202}


def read_requirements(ref):
    """A "Requires Ratchet - Honored" or "Requires Fishing (50)" line as something the game can be asked."""
    n = 0
    for item in ref['items'].values():
        r = item.get('restrictions') or {}
        text = r.get('text') or ''
        rep = re.match(r'Requires (.+) - (\w+)$', text)
        skill = re.match(r'Requires (\w+) \((\d+)\)(.*)$', text)
        if rep and rep[2] in STANDINGS:
            r.update(reputation=rep[1], standing=STANDINGS.index(rep[2]) + 1)
        elif skill and skill[3]:
            # The set's own line: its bonus asks for the skill, the piece doesn't.
            del r['text']
        elif skill and not r.get('skill') and skill[1] in SKILLS:
            r.update(skill=SKILLS[skill[1]], skillRank=int(skill[2]))
        else:
            continue
        n += 1
    return n


# Forever writes some stats as green lines without "Equip:".
GREEN = re.compile(r'(?:Restores \+?\d+ (?:mana|health) per 5 sec\.?|\+\d+ (?:Block Value|Ranged Attack Power|Attack Power))')


def parse_tooltip(id_, tip, base):
    item = dict(base)
    item.update(id=id_, name=ascii_text(tip['name']), icon=tip.get('icon', base.get('icon')),
                quality=tip.get('quality', base.get('quality', 1)))
    raw = tip.get('tooltip', '').replace('\\"', '"')
    text = html.unescape(re.sub('<[^>]*>', '', re.sub(r'<br\s*/?>|</tr>|</t[dh]>|</?div\b[^>]*>|</?table\b[^>]*>', '\n', raw, flags=re.I)))
    lines = [re.sub(r'\s+', ' ', s).strip() for s in text.splitlines() if s.strip()]
    stats, unresolved = {}, []
    for line in lines:
        if line.startswith(('Chance on hit:', 'Use:', 'Set:', '(')) and ('Set:' in line or line.startswith(('Chance on hit:', 'Use:'))):
            unresolved.append(line)
            continue
        for label, key in STAT_NAMES.items():
            m = re.fullmatch(r'\+?\s*(-?\d+) '+label, line)
            if m:
                stats[key] = stats.get(key, 0) + int(m[1])
        if GREEN.fullmatch(line):
            resolve_equip(line, stats)
        elif line.startswith('Equip:') and not resolve_equip(line, stats):
            unresolved.append(line)
    item['stats'] = stats
    item['complete'] = {'stats': bool(raw), 'restrictions': bool(raw), 'effects': not unresolved and bool(raw)}
    item['warnings'] = [ascii_text(s) for s in unresolved]
    item['effects'] = item.get('effects', [])
    item['restrictions'] = dict(item.get('restrictions', {}))
    for pattern, key in [(r'Requires Level\s+(\d+)', 'requiredLevel'), (r'Item Level\s+(\d+)', 'level')]:
        m = re.search(pattern, text)
        if m:
            item[key] = int(m[1])
    m = re.search(r'(\d+(?:\.\d+)?) damage per second', text)
    if m:
        item['damage'] = float(m[1])
    m = re.search(r'Speed\s+(\d+(?:\.\d+)?)', text)
    if m:
        item['speed'] = float(m[1])
    m = re.search(r'Classes:\s*([^\n]+)', text)
    if m:
        item['restrictions']['classes'] = [s.strip().upper() for s in m[1].split(',')]
    if 'Unique-Equipped' in text:
        item['restrictions']['unique'] = str(base.get('uniqueGroup') or id_)
    for line in lines:
        if line.startswith('Requires ') and not re.match(r'Requires Level\b', line):
            # Keep non-level requirements conservative until a reader resolves their IDs.
            item['restrictions']['text'] = ascii_text(line)
    item['random'] = 'Random enchantment' in text or 'Random Enchantment' in text
    if item['random']:
        item['complete']['stats'] = False
    item['tradable'] = 'Binds when equipped' in text or 'Binds when used' in text
    item['evidence'] = 'forever-tooltip'
    item['sourceIDs'] = base.get('sourceIDs', [])
    return item


# ItemSparse's stat types that are plain numbers (percentages use other scales), and the
# budget column each inventory type draws from.
CLIENT_STATS = {3: 'agi', 4: 'str', 5: 'int', 6: 'spi', 7: 'sta', 39: 'rap', 43: 'mp5', 46: 'hp5', 48: 'blockValue'}
PRIMARY = ('agi', 'str', 'int', 'spi', 'sta')
BUDGET = {1: 0, 5: 0, 7: 0, 17: 0, 20: 0, 3: 1, 6: 1, 8: 1, 10: 1, 12: 1, 2: 2, 9: 2, 11: 2, 14: 2, 16: 2,
          22: 2, 23: 2, 13: 3, 21: 3, 15: 4, 25: 4, 26: 4}


def client_stats(rows, items):
    """{item: {stat: n}} the client gives an item. ItemSparse stores each stat as a share (1/10000)
    of a budget set by item level, quality and slot; the budget comes from the stats already known."""
    def group(row):
        return row['ItemLevel'], row['OverallQualityID'], BUDGET.get(int(row['InventoryType']), 9)

    def shares(row):
        out = {}
        for n in range(10):
            stat = CLIENT_STATS.get(int(row['StatModifier_bonusStat_%d' % n]))
            share = float(row['StatPercentEditor_%d' % n])
            if stat and share:
                out[stat] = out.get(stat, 0) + share
        return out

    rows = [r for r in rows if r['ID'] in items]
    budgets = {}
    for row in rows:
        known = items[row['ID']].get('stats', {})
        low, high = budgets.get(group(row), (0, math.inf))
        for stat, share in shares(row).items():
            if stat in PRIMARY and share > 0 and known.get(stat, 0) > 0:
                a, b = (known[stat] - .5) / share * 1e4, (known[stat] + .5) / share * 1e4
                if a <= high and b >= low:
                    low, high = max(a, low), min(b, high)
        budgets[group(row)] = low, high
    out = {}
    for row in rows:
        low, high = budgets[group(row)]
        if high == math.inf:
            continue
        found = {stat: int(math.copysign(math.floor(abs(share) * (low + high) / 2e4 + .5), share))
                 for stat, share in shares(row).items()}
        out[row['ID']] = {stat: n for stat, n in found.items() if n}
    return out


def fill_client_stats(ref, rows):
    """Add the stats an item's stored tooltip reading left out; never changes one it has."""
    filled = {}
    for key, stats in client_stats(rows, ref['items']).items():
        item = ref['items'][key]
        for stat, n in stats.items():
            if item['complete'].get('stats') and stat not in item['stats']:
                item['stats'][stat] = n
                filled.setdefault(stat, []).append(int(key))
    return filled


def read_csv(cache, name):
    with (cache/(name+'.csv')).open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))


def quest_facts(ref, quests, npcs, objects, record=None):
    """Keep the recorded contacts and prerequisite links for reward quests."""
    from questfacts import record as database_record, ZONES
    record = record or database_record
    zones = {area: (name, map_id) for name, (area, map_id) in ZONES.items()}
    zones[17] = ('The Barrens', 1413)
    zones[36] = ('Alterac Mountains', 1416)
    capital_sides = {1453: 'Alliance', 1455: 'Alliance', 1457: 'Alliance',
                     1454: 'Horde', 1456: 'Horde', 1458: 'Horde'}

    def contacts(edges):
        out = []
        for kind, records in ((1, npcs), (2, objects)):
            for id_ in sorted(set(edges.get(kind, {}).values())):
                entity = record(records, id_)
                if not entity.get('name'):
                    continue
                name = ascii_text(entity['name'])
                mapped = False
                for area, points in sorted(entity.get('spawns', {}).items()):
                    if area not in zones:
                        continue
                    xy = next((p for p in points.values()
                               if 0 <= p.get(1, -1) <= 100 and 0 <= p.get(2, -1) <= 100), None)
                    if xy is None:
                        continue
                    zone, map_id = zones[area]
                    where = {'name': name, 'zone': zone, 'map': map_id, 'x': round(xy[1], 2), 'y': round(xy[2], 2)}
                    if map_id in capital_sides:
                        where['faction'] = capital_sides[map_id]
                    out.append(where)
                    mapped = True
                if not mapped:
                    out.append({'name': name})
        return out

    pending = sorted({s['quest'] for s in ref['sources'].values() if s.get('quest')})
    seen, facts = set(), {}
    for id_ in pending:
        if id_ in seen:
            continue
        seen.add(id_)
        q = record(quests, id_)
        if not q.get('name'):
            continue
        previous = sorted({p for field in ('preQuestSingle', 'preQuestGroup')
                           for p in q.get(field, {}).values() if p > 0})
        pending.extend(previous)
        facts[str(id_)] = {'id': id_, 'name': ascii_text(q['name']),
                           'start': contacts(q.get('startedBy', {})), 'finish': contacts(q.get('finishedBy', {})),
                           'previous': previous}
    return facts


def fetch_catalog(args, cache):
    """Read existing pinned quest/game facts and fetch only independently served item tooltips."""
    from questfacts import lua_reader, entity, record, REV, ZONES
    import questfacts
    build = args.build or json.loads((ROOT/'tools/reference/forever.json').read_text())['build']
    input_cache = args.cache or ROOT/'tools/.cache'
    game = input_cache/build
    quest_cache = input_cache/('questiedb-'+REV[:7])
    if not quest_cache.exists():
        quest_cache = input_cache/('quest-records-'+REV[:7])
    questfacts.CACHE = quest_cache
    lu, read = lua_reader()
    data = {kind: entity(lu, read, 'forever', kind) for kind in ('item','npc','object','quest')}
    sparse = {r['ID']: r for r in read_csv(game, 'ItemSparse')}
    client = {r['ID']: r for r in read_csv(game, 'Item')}
    area = {int(r['ID']): r for r in read_csv(game, 'AreaTable')}
    maps = {int(r['ID']): r for r in read_csv(game, 'Map')}
    zone_maps = {a: m for a, m in ZONES.values()}
    items, sources = {}, {}
    def source(item, kind, entity_id):
        key = f'{kind}:{entity_id}:{item["id"]}'
        e = record(data['quest' if kind == 'quest' else 'object' if kind == 'object' else 'npc'], entity_id)
        s = {'id': key, 'type': kind, 'item': item['id'], 'name': ascii_text(e.get('name', str(entity_id))), 'evidence': 'database-reference'}
        s['quest' if kind == 'quest' else 'object' if kind == 'object' else 'npc'] = entity_id
        positions = e.get('spawns', {})
        if kind == 'quest':
            s['requiredLevel'] = e.get('requiredLevel', 1)
            s['prerequisites'] = list((e.get('preQuestSingle') or {}).values()) + list((e.get('preQuestGroup') or {}).values())
            races = e.get('requiredRaces', 0)
            if races:
                # Match the existing reader's faction masks, including new races.
                s['faction'] = 'Alliance' if races & 0x10000004D and not races & 0x2000000B2 else 'Horde' if races & 0x2000000B2 and not races & 0x10000004D else 'All'
            starts = e.get('startedBy', {}).get(1, {})
            npc = next(iter(starts.values()), None)
            if npc:
                s['giver'] = npc
                giver = record(data['npc'], npc)
                s['giverName'] = ascii_text(giver.get('name', str(npc)))
                positions = giver.get('spawns', {})
        for zone, coords in positions.items():
            s.setdefault('zone', ascii_text(area.get(zone, {}).get('AreaName_lang', str(zone))))
            a = area.get(zone, {})
            inst = maps.get(int(a.get('ContinentID') or 0), {})
            if int(inst.get('InstanceType') or 0) in (1, 2) and kind not in ('quest','vendor'):
                s['type'] = 'raidTrash' if int(inst['InstanceType']) == 2 else 'dungeonTrash'
                if s['type'] == 'raidTrash':
                    s['raid'] = True
                s['instance'] = int(inst['ID']); s['dungeon'] = ascii_text(inst.get('MapName_lang', s['zone']))
                # Elite dungeon creatures are not necessarily bosses; keep this explicit.
            for xy in coords.values():
                if zone in zone_maps and 0 <= xy.get(1, -1) <= 100 and 0 <= xy.get(2, -1) <= 100:
                    s.update(map=zone_maps[zone], x=round(xy[1], 2), y=round(xy[2], 2))
                    break
            if s.get('map'):
                break
        sources[key] = s
        item['sourceIDs'].append(key)
    item_keys = set(int(k) for k in data['item'][1].keys()) | set(int(k) for k in sparse)
    for id_ in sorted(item_keys):
        key = str(id_)
        c, sp = client.get(key), sparse.get(key, {})
        if not c or int(c['InventoryType']) not in SLOTS or int(c['ClassID']) not in (2, 4):
            continue
        old = record(data['item'], id_)
        level = int(sp.get('RequiredLevel') or old.get('requiredLevel', 0))
        if level > 60 or level < 0:
            continue
        item = {'id': id_, 'name': ascii_text(sp.get('Display_lang') or old.get('name') or ('Item '+key)),
                'slot': SLOTS[int(c['InventoryType'])], 'classID': int(c['ClassID']), 'subclassID': int(c['SubclassID']),
                'requiredLevel': level, 'level': int(sp.get('ItemLevel') or old.get('itemLevel',0)),
                'icon': int(c['IconFileDataID']), 'stats': {}, 'effects': [], 'restrictions': {},
                'complete': {'stats': False, 'effects': False, 'restrictions': False}, 'sourceIDs': []}
        if sp:
            cm = int(sp.get('AllowableClass') or -1)
            if cm not in (-1, 0):
                item['restrictions']['classMask'] = cm
            if int(sp.get('ItemSet') or 0):
                item['restrictions']['set'] = int(sp['ItemSet'])
            if int(sp.get('RequiredSkill') or 0):
                item['restrictions'].update(skill=int(sp['RequiredSkill']), skillRank=int(sp.get('RequiredSkillRank') or 0))
        items[key] = item
        for field, kind in [('questRewards','quest'),('npcDrops','creature'),('objectDrops','object'),('vendors','vendor')]:
            for n in (old.get(field) or {}).values():
                source(item, kind, int(n))
    ref = {'schema': 1, 'build': build, 'items': items, 'sources': sources, 'enchants': {}}
    ref['questFacts'] = quest_facts(ref, data['quest'], data['npc'], data['object'])
    ref['sourceCreatureLevels'] = source_creature_levels(sources, data['npc'])
    # Existing profession output records are client-verified source links.
    game_ref = json.loads((ROOT/'tools/reference/forever.json').read_text())
    bosses={e[1].casefold() for instance in game_ref['quests']['instances'].values() for e in instance.get('encounters',[])}
    for s in sources.values():
        if s['type'] in ('dungeonTrash','raidTrash') and s['name'].casefold() in bosses:
            s['type']='boss'
        elif s['type']=='creature' and s.get('npc') and record(data['npc'],s['npc']).get('rank')==4:
            s['type']='rare'
    for key,item in items.items():
        sp=sparse.get(key,{})
        faction=int(sp.get('MinFactionID') or 0); rank=int(sp.get('RequiredPVPRank') or 0)
        if faction:
            sid='reputation:'+key
            sources[sid]={'id':sid,'item':item['id'],'type':'reputation','name':'Faction '+str(faction),
                          'reputation':faction,'standing':int(sp.get('MinReputation') or 0),'evidence':'client'}
            item['sourceIDs'].append(sid)
        if rank:
            sid='pvp:'+key
            sources[sid]={'id':sid,'item':item['id'],'type':'pvp','name':'PvP reward','rank':rank,'evidence':'client'}
            item['sourceIDs'].append(sid)
    for prof, p in game_ref['professions'].items():
        for name, r in p.get('recipes', {}).items():
            made = r.get('makes')
            # makes uses a product name; match exact names, never synthesize an item ID.
            for it in (i for i in items.values() if made and i['name'] == made[0]):
                key = f'craft:{r["spell"]}:{it["id"]}'
                sources[key] = {'id':key,'type':'craft','item':it['id'],'name':prof+': '+ascii_text(name),
                                'profession':prof.upper(), 'recipe':r['spell'],'materials':dict(r.get('mats',[])),'evidence':'client'}
                it['sourceIDs'].append(key)
    from gamedata import Tables, Spells
    ref['enchants']=build_enchants(Spells(Tables(str(game))),game_ref['professions']['Enchanting']['recipes'])
    atomic_write(cache/'base.json', json.dumps(ref, sort_keys=True, separators=(',',':')))
    manifest = {'schema':1,'build':build,'retrieved':str(date.today()),'sources':[
        {'url':'https://wago.tools/db2/Item/csv?build='+build, 'revision':build,'fields':'identity,slot,subclass,restrictions'},
        {'url':'https://github.com/Questie/QuestieDB/tree/'+REV,'revision':REV,'fields':'acquisition facts; reference evidence, not confirmed live drop rates'},
        {'url':'https://nether.wowhead.com/forever/tooltip/item/{id}', 'revision':str(date.today()),'fields':'name,stats,requirements,effects'}],
        'hashes':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in (game/'Item.csv',game/'ItemSparse.csv')},
        'notes':'Derived factual records. Acquisition reference is not proof of live server tuning; unknowns remain unknown.'}
    atomic_write(cache/'manifest.json', json.dumps(manifest, indent=2))
    tipdir = cache/'tips'; tipdir.mkdir(parents=True, exist_ok=True)
    pending = [k for k in items if not (tipdir/(k+'.json')).exists()]
    def download(key):
        u = 'https://nether.wowhead.com/forever/tooltip/item/'+key
        try:
            with urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'LevelingCodex-loot/1.0'}),timeout=20) as response:
                tip = json.load(response)
            atomic_write(tipdir/(key+'.json'), json.dumps(tip, ensure_ascii=True))
            return True
        except Exception:
            return False
    print('catalog candidates:', len(items), 'sources:',len(sources),'tooltips to fetch:',len(pending), flush=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        for n, ok in enumerate(pool.map(download, pending), 1):
            if n % 250 == 0:
                print('tooltips processed:',n,'/',len(pending),flush=True)


if __name__ == '__main__':
    raise SystemExit(main())
