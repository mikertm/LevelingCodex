"""Acquisition facts newer than the pinned quest database revision, and the gear items the client
tables didn't list: writes tools/reference/loot-more.json, which ``lootdata.py build`` / ``resolve``
add to the catalog (add_more).

    python3 tools/lootsources.py make --database QuestieDB_Forever.toc --tips DIR --client DIR
                                      [--fresh DIR]

``--database`` is the packaged QuestieDB (its team allows GPL reuse of the data; only derived facts
are kept here, never the database itself), ``--tips`` the Forever tooltips of items the catalog lacks,
``--fresh`` newer tooltips of items it has, ``--client`` a build's tables (Item, ItemSparse,
AreaTable, Map). Needs ``pip install cbor2``.

A reward, drop or vendor only goes in when the database records it or an item page for Forever shows
it (CONFIRMED). Another add-on's list is never a source: see tools/audits/2027-01-01-loot-upgrades.md.
"""
import argparse
import base64
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
import lootdata as L  # noqa: E402
from questfacts import ZONES  # noqa: E402

OUT = ROOT / 'tools/reference/loot-more.json'
FIELDS = {
    'Quest': {1: 'name', 2: 'startedBy', 3: 'finishedBy', 4: 'requiredLevel', 5: 'questLevel', 6: 'requiredRaces',
              7: 'requiredClasses', 12: 'preQuestGroup', 13: 'preQuestSingle'},
    'Npc': {1: 'name', 4: 'minLevel', 5: 'maxLevel', 6: 'rank', 7: 'spawns', 13: 'friendlyToFaction'},
    'Object': {1: 'name', 4: 'spawns'},
    'Item': {1: 'name', 2: 'npcDrops', 3: 'objectDrops', 6: 'questRewards', 14: 'vendors'},
}
ALLIANCE, HORDE = 0x10000004D, 0x2000000B2
# Quest rewards read on the quest's own page for Forever (outof.games, January 2027).
CONFIRMED = {
    86813: (260168, 260169, 260171), 91611: (260210, 260211, 260212), 92591: (275347,),
    97405: (277979, 277980, 277981), 608: (4138, 270092, 270093), 98: (2043, 2044, 270053),
    206: (4125, 270096, 270097), 231: (2000, 270051), 296: (3493, 3566, 3682, 5246, 270039),
    611: (4120, 270076, 270077), 613: (4129, 270090, 270091), 614: (11469, 270100), 685: (4745, 5247, 270080),
    1012: (5813, 270048, 270049), 1166: (10702, 270086, 270087), 95646: (271664, 271667, 271670),
    94533: (274942, 274943, 274944, 274946), 95611: (274035,), 95615: (274915, 274916, 274918),
}
MOST = 8  # creatures listed for one item: past this it is a world drop


# Season of Discovery's sellers, still in the database.
LEFTOVER_VENDORS = {214954, 233335, 233428, 230317, 230319, 230565, 230566}
# The beta's last day (October 2026): item level 30 copies of Molten Core's gear from every enemy of the
# starting zones, and legendaries from Super Hogger. None of it is in the live game.
EVENT_ITEMS = L.EVENT_ITEMS
EVENT_NPCS = {278256, 278863}


def plain(value):
    """CBOR rows as the nested, 1-based dicts questfacts gives."""
    if isinstance(value, bytes):
        return value.decode('utf-8', 'replace')
    if isinstance(value, list):
        return {n: plain(v) for n, v in enumerate(value, 1) if v is not None}
    if isinstance(value, dict):
        return {plain(k): plain(v) for k, v in value.items()}
    return value


def read_database(path):
    import cbor2
    raw = {}
    with open(path, encoding='utf-8') as f:
        for line in f:
            m = re.match(r'## X-(Item|Npc|Object|Quest)-(\d+)-(S|\d+)(?:-(\d+))?: (.*)', line.rstrip('\r\n'))
            if m:
                raw.setdefault((m[1], int(m[2]), m[3]), {})[int(m[4] or 0)] = m[5]
    out = {kind: {} for kind in FIELDS}
    for (kind, id_, field), parts in raw.items():
        text = ''.join(parts[n] for n in sorted(parts) if n) if len(parts) > 1 else parts[0]
        value = cbor2.loads(base64.b64decode(text))
        row = out[kind].setdefault(id_, {})
        if field == 'S':
            row.update(value if isinstance(value, dict) else {n: v for n, v in enumerate(value, 1)})
        else:
            row[int(field)] = value
    return {kind: {id_: {name: plain(row[n]) for n, name in FIELDS[kind].items() if row.get(n) is not None}
                   for id_, row in rows.items()} for kind, rows in out.items()}


def quest_limits(quest):
    """Who may take a quest: {faction, races (a mask, when it is narrower than a side), classMask}."""
    races, out = quest.get('requiredRaces') or 0, {}
    if races:
        a, h = races & ALLIANCE, races & HORDE
        out['faction'] = 'Alliance' if a and not h else 'Horde' if h and not a else 'All'
        if a not in (0, ALLIANCE) or h not in (0, HORDE):
            out['races'] = races
    if quest.get('requiredClasses'):
        out['classMask'] = quest['requiredClasses']
    return out


class Builder:
    def __init__(self, db, client):
        self.db = db
        self.area = {int(r['ID']): r for r in L.read_csv(client, 'AreaTable')}
        self.maps = {int(r['ID']): r for r in L.read_csv(client, 'Map')}
        self.zones = {a: m for a, m in ZONES.values()}
        game = json.loads((ROOT / 'tools/reference/forever.json').read_text(encoding='utf-8'))
        self.professions = game['professions']
        self.bosses = {e[1].casefold() for i in game['quests']['instances'].values() for e in i.get('encounters', [])}

    def place(self, source, spawns, kind):
        """The zone and first known spot; a dungeon or raid enemy gets its instance."""
        for zone, coords in spawns.items():
            row = self.area.get(zone, {})
            source.setdefault('zone', L.ascii_text(row.get('AreaName_lang', zone)))
            instance = self.maps.get(int(row.get('ContinentID') or 0), {})
            if int(instance.get('InstanceType') or 0) in (1, 2) and kind in ('creature', 'object'):
                raid = int(instance['InstanceType']) == 2
                source['type'] = 'raidTrash' if raid else 'dungeonTrash'
                if raid:
                    source['raid'] = True
                source.update(instance=int(instance['ID']), dungeon=L.ascii_text(instance['MapName_lang']))
            for xy in coords.values():
                if zone in self.zones and 0 <= xy.get(1, -1) <= 100 and 0 <= xy.get(2, -1) <= 100:
                    source.update(map=self.zones[zone], x=round(xy[1], 2), y=round(xy[2], 2))
                    return

    def source(self, kind, id_, item, evidence='database-reference'):
        entity = self.db[{'quest': 'Quest', 'object': 'Object'}.get(kind, 'Npc')].get(id_)
        if not entity or not entity.get('name'):
            return None
        s = {'id': f'{kind}:{id_}:{item}', 'type': kind, 'item': item, 'name': L.ascii_text(entity['name']),
             'evidence': evidence}
        s[{'quest': 'quest', 'object': 'object'}.get(kind, 'npc')] = id_
        spawns = entity.get('spawns', {})
        if kind == 'quest':
            s['requiredLevel'] = entity.get('requiredLevel', 1)
            s['prerequisites'] = [*(entity.get('preQuestSingle') or {}).values(),
                                  *(entity.get('preQuestGroup') or {}).values()]
            s.update(quest_limits(entity))
            npc = next(iter(entity.get('startedBy', {}).get(1, {}).values()), None)
            if npc:
                giver = self.db['Npc'].get(npc, {})
                s.update(giver=npc, giverName=L.ascii_text(giver.get('name', npc)))
                spawns = giver.get('spawns', {})
        elif kind == 'vendor' and entity.get('friendlyToFaction') in ('A', 'H'):
            s['faction'] = {'A': 'Alliance', 'H': 'Horde'}[entity['friendlyToFaction']]
        self.place(s, spawns, kind)
        if s['type'] in ('dungeonTrash', 'raidTrash') and s['name'].casefold() in self.bosses:
            s['type'] = 'boss'
        elif s['type'] == 'creature' and entity.get('rank') in (2, 4):
            s['type'] = 'rare'
        return s

    def quest_start(self, quest):
        """The quest's own level, and where it starts when nobody gives it: a poster, a chest or an item."""
        out, start = {}, quest.get('startedBy') or {}
        if 0 < (quest.get('questLevel') or 0) <= 70:
            out['questLevel'] = quest['questLevel']
        if start.get(1):
            return out
        for id_ in (start.get(2) or {}).values():
            thing = self.db['Object'].get(id_, {})
            if thing.get('name'):
                spot = {'giverName': L.ascii_text(thing['name'])}
                self.place(spot, thing.get('spawns') or {}, 'giver')
                return {**out, **spot}
        for id_ in (start.get(3) or {}).values():
            thing = self.db['Item'].get(id_, {})
            if thing.get('name'):
                return {**out, 'startItem': L.ascii_text(thing['name'])}
        return out

    def crafts(self, item):
        for prof, p in self.professions.items():
            for name, r in p.get('recipes', {}).items():
                if (r.get('makes') or [None])[0] in (item['name'], 'item %d' % item['id']):
                    yield {'id': 'craft:%d:%d' % (r['spell'], item['id']), 'type': 'craft', 'item': item['id'],
                           'name': prof + ': ' + L.ascii_text(name), 'profession': prof.upper(), 'recipe': r['spell'],
                           'materials': dict(r.get('mats', [])), 'evidence': 'client'}


def new_item(id_, tip, client, sparse):
    c = client.get(str(id_))
    if not c or int(c['InventoryType']) not in L.SLOTS or int(c['ClassID']) not in (2, 4):
        return None
    sp = sparse.get(str(id_), {})
    base = {'slot': L.SLOTS[int(c['InventoryType'])], 'classID': int(c['ClassID']), 'subclassID': int(c['SubclassID']),
            'requiredLevel': int(sp.get('RequiredLevel') or 0), 'level': int(sp.get('ItemLevel') or 0),
            'restrictions': {}, 'sourceIDs': []}
    if int(sp.get('AllowableClass') or -1) not in (-1, 0):
        base['restrictions']['classMask'] = int(sp['AllowableClass'])
    if int(sp.get('ItemSet') or 0):
        base['restrictions']['set'] = int(sp['ItemSet'])
    return L.parse_tooltip(id_, tip, base)


def read_tips(folder):
    out = {}
    for path in sorted(Path(folder).glob('*.json')) if folder else ():
        tip = json.loads(path.read_text(encoding='utf-8'))
        if tip.get('name') and tip.get('tooltip'):
            out[int(path.stem)] = tip
    return out


def make(args):
    db = read_database(args.database)
    ref = json.loads(L.REF.read_text(encoding='utf-8'))
    have = {k: v for k, v in ref['items'].items() if v.get('evidence') != 'more-loot'}
    old = {k for k, s in ref['sources'].items() if s.get('added') != 'more'}
    client = {r['ID']: r for r in L.read_csv(args.client, 'Item')}
    sparse = {r['ID']: r for r in L.read_csv(args.client, 'ItemSparse')}
    build = Builder(db, args.client)
    items, sources, skipped = {}, {}, {}

    def put(source):
        if source and source['id'] not in old:
            sources[source['id']] = dict(source, added='more')
            return True

    confirmed = {}
    for quest, rewards in CONFIRMED.items():
        for item in rewards:
            confirmed.setdefault(item, []).append(quest)
    for id_, tip in read_tips(args.tips).items():
        if str(id_) in have or id_ in EVENT_ITEMS:
            continue
        item = new_item(id_, tip, client, sparse)
        if not item or item.get('requiredLevel', 0) > 60:
            skipped[id_] = tip['name']
            continue
        items[str(id_)] = dict(item, evidence='more-loot')
    fresh = {}
    for id_, tip in read_tips(args.fresh).items():
        base = have.get(str(id_))
        if base:
            new = L.parse_tooltip(id_, tip, base)
            fresh[str(id_)] = {k: new[k] for k in ('stats', 'complete', 'warnings', 'damage', 'speed', 'level',
                                                   'requiredLevel', 'quality', 'random', 'tradable') if k in new}
    for key in sorted({*have, *items}, key=int):
        id_, row = int(key), db['Item'].get(int(key), {})
        for quest in sorted({*(row.get('questRewards') or {}).values()}):
            put(build.source('quest', quest, id_))
        for quest in confirmed.get(id_, ()):
            put(build.source('quest', quest, id_, 'item-page'))
        # Season of Discovery's own dungeon set sellers: still in the database, but Forever gives that
        # set through the original quests, and its copies carry no level at all.
        for npc in sorted({*(row.get('vendors') or {}).values()} - LEFTOVER_VENDORS):
            put(build.source('vendor', npc, id_))
        if key in items:
            for craft in build.crafts(items[key]):
                put(craft)
        # Drops of an item that has sources already are mostly world drops seen once: only for the rest.
        if any(s['item'] == id_ for s in sources.values()) or (key in have and any(s in old for s in have[key]['sourceIDs'])):
            continue
        drops = [build.source('creature', n, id_) for n in (row.get('npcDrops') or {}).values() if n not in EVENT_NPCS]
        drops += [build.source('object', n, id_) for n in (row.get('objectDrops') or {}).values()]
        drops = [d for d in drops if d]
        placed = [d for d in drops if d.get('zone')] or drops
        if len(placed) > MOST:
            put({'id': 'world:%d' % id_, 'type': 'world', 'item': id_, 'name': 'World drop',
                 'evidence': 'database-reference', 'note': 'Seen on %d kinds of enemies.' % len(placed)})
        else:
            for drop in placed:
                put(drop)
    # An item nobody is known to give can't be got: it stays out of the catalog.
    import pvploot
    sourced = {str(s['item']) for s in sources.values()} | {
        str(s['item']) for s in pvploot.premier_sources({**have, **items}).values()} | {
        k for k, item in items.items() if list(pvploot.reputation_sources(item))}
    for key in [k for k in items if k not in sourced]:
        del items[key]
    # Who may take each reward quest the catalog already had.
    limits = {}
    for s in [*ref['sources'].values(), *sources.values()]:
        if s.get('quest') and s['quest'] in db['Quest']:
            limits[str(s['quest'])] = {**build.quest_start(db['Quest'][s['quest']]), **{
                k: v for k, v in quest_limits(db['Quest'][s['quest']]).items() if v != 'All'}}
    facts = L.quest_facts({'sources': sources}, db['Quest'], db['Npc'], db['Object'],
                          record=lambda table, id_: table.get(id_, {}))
    levels = {str(s['npc']): db['Npc'][s['npc']]['minLevel'] for s in sources.values()
              if s.get('npc') and (db['Npc'][s['npc']].get('minLevel') or 0) > 0}
    # "Unique" on a tooltip (one to carry) or "Unique-Equipped" (one to wear): never a second one for the other hand or finger.
    unique = sorted(int(k) for k in {*have, *items} if k in sparse and (
        int(sparse[k]['MaxCount'] or 0) == 1 or int(sparse[k]['Flags_0'] or 0) & 0x80000))
    # Enemies one side is friends with: only the other side can kill them. By name, since rares carry no ID.
    friends, kills = {}, {s['name'] for s in [*ref['sources'].values(), *sources.values()] if s['type'] in L.KILLS}
    for npc in db['Npc'].values():
        name = L.ascii_text(npc.get('name') or '')
        if name in kills:
            friends.setdefault(name, set()).add(npc.get('friendlyToFaction'))
    killable = {name: 'Horde' if side == {'A'} else 'Alliance' for name, side in sorted(friends.items())
                if side in ({'A'}, {'H'})}
    out = {'schema': 1, 'items': items, 'unique': unique, 'killable': killable, 'fresh': fresh, 'sources': sources,
           'questLimits': {k: v for k, v in sorted(limits.items()) if v},
           'questFacts': {k: v for k, v in facts.items() if k not in ref.get('questFacts', {})
                          or ref['questFacts'][k].get('added')}, 'creatures': levels}
    L.atomic_write(OUT, json.dumps(out, sort_keys=True, separators=(',', ':')) + '\n')
    print('items', len(items), 'refreshed', len(fresh), 'sources', len(sources), 'quest limits', len(out['questLimits']),
          'not in the client tables', len(skipped))


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('command', choices=['make'])
    p.add_argument('--database', type=Path, required=True)
    p.add_argument('--tips', type=Path)
    p.add_argument('--fresh', type=Path)
    p.add_argument('--client', type=Path, required=True)
    make(p.parse_args())
