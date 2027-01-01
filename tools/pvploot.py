"""Where Forever's PvP and battleground reputation gear comes from (checked 2026-12-23).

Forever's PvP vendors sell its own "Premier" gear. The original game's rank gear (Knight-Captain's,
Grand Marshal's and the like) is still in the client's tables, but nobody sells it: its sources go.
tools/lootdata.py's `resolve` and `build` call `apply(ref)`; running it again changes nothing.
Sources: tools/audits/2026-12-23-loot-gear-audit.md ("Third pass").
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# (faction, what they sell): vendor, NPC, map, x, y, zone.
VENDORS = {
    ('Alliance', 'armor'): ('Captain Dirgehammer', 12777, 1453, 75.8, 67.0, "Champions' Hall, Stormwind"),
    ('Alliance', 'weapon'): ("Captain O'Neal", 12782, 1453, 74.4, 67.4, "Champions' Hall, Stormwind"),
    ('Alliance', 'rank'): ('Master Sergeant Biggins', 12781, 1453, 75.0, 67.6, "Champions' Hall, Stormwind"),
    ('Horde', 'armor'): ('Lady Palanseer', 12792, 1454, 37.0, 65.6, 'Hall of Legends, Orgrimmar'),
    ('Horde', 'weapon'): ('Sergeant Thunderhorn', 14581, 1454, 36.6, 66.2, 'Hall of Legends, Orgrimmar'),
    ('Horde', 'rank'): ('Brave Stonehide', 12793, 1454, 40.6, 68.5, 'Hall of Legends, Orgrimmar'),
}
# NPCs the pinned quest database lists as selling the original rank gear.
OLD_VENDORS = {12777, 12781, 12782, 12784, 12785, 12792, 12793, 12794, 12799, 12805, 14581}

WSG, AB, AV, DI = 'Warsong Gulch', 'Arathi Basin', 'Alterac Valley', 'Darkspear Islands'
# Slot: Honor and marks of the blue piece; name, rank and Honor of the seal that makes it epic.
ARMOR = {
    'WRIST': (4500, 10, WSG, 'Wrist', 8, 1200), 'WAIST': (6000, 10, AB, 'Belt', 8, 1500),
    'FEET': (7500, 10, DI, 'Feet', 9, 1500), 'HAND': (7500, 10, WSG, 'Hands', 10, 2250),
    'SHOULDER': (6350, 10, AB, 'Shoulder', 12, 2250), 'LEGS': (9000, 15, WSG, 'Legs', 12, 2650),
    'HEAD': (9000, 15, AV, 'Head', 13, 2650), 'CHEST': (9350, 15, AB, 'Chest', 13, 2650),
}
ARMOR['ROBE'] = ARMOR['CHEST']
ALLIANCE_TITLES = ("Field Marshal's", "Marshal's", "Knight-Captain's", "Knight-Champion's", "Lieutenant Commander's")
HORDE_TITLES = ("Warlord's", "General's", "Legionnaire's", "Centurion's", "Champion's")
TITLED = re.compile(r"^Premier (%s) (.+)" % '|'.join(ALLIANCE_TITLES + HORDE_TITLES))
# Rank rewards: item: (faction, rank, price).
RANK_ITEMS = {
    272578: ('Horde', 3, '4,500 Honor and 10 Arathi Basin marks'),
    272589: ('Horde', 3, '4,500 Honor and 10 Arathi Basin marks'),
    272698: ('Alliance', 3, '4,500 Honor and 10 Arathi Basin marks'),
    272699: ('Alliance', 3, '4,500 Honor and 10 Arathi Basin marks'),
    274968: ('Horde', 4, '7,500 Honor and 10 Darkspear Islands marks'),
    274969: ('Alliance', 4, '7,500 Honor and 10 Darkspear Islands marks'),
    274444: ('Horde', 2, '5,250 Honor and about 1g 50s'),
    274445: ('Alliance', 2, '5,250 Honor and about 1g 50s'),
}

# Battleground reputations: ID, faction, quartermaster, NPC (when known), map, x, y, zone.
REPUTATIONS = {
    'Silverwing Sentinels': (890, 'Alliance', 'Illiyana Moonblaze', 14753, 1440, 61.5, 83.9, 'Ashenvale'),
    'Warsong Outriders': (889, 'Horde', 'Kelm Hargunth', 14754, 1413, 46.6, 8.4, 'The Barrens'),
    'The League of Arathor': (509, 'Alliance', 'Samuel Hawke', 15127, 1417, 46.0, 45.2, 'Arathi Highlands'),
    'The Defilers': (510, 'Horde', 'Rutherford Twing', 15126, 1417, 73.4, 29.7, 'Arathi Highlands'),
    'Stormpike Guard': (730, 'Alliance', 'Thanthaldis Snowgleam', 13217, 1416, 39.5, 81.7, 'Alterac Mountains'),
    'Frostwolf Clan': (729, 'Horde', 'Jekyll Flandring', 13219, 1416, 62.8, 59.3, 'Alterac Mountains'),
    'Theramore Expeditionary Force': (2799, 'Alliance', 'Bryanna Embreeze', None, 1413, 63.4, 58.8, 'The Barrens'),
    'Darkspear Raiders': (2798, 'Horde', 'Creeg Bothunk', None, 1413, 64.7, 34.1, 'The Barrens'),
}
# Both sides sell these; the client names one side only.
SISTER = {'Silverwing Sentinels': 'Warsong Outriders', 'Stormpike Guard': 'Frostwolf Clan'}
SISTER.update({b: a for a, b in SISTER.items()})
STANDINGS = {'Neutral': 3, 'Friendly': 4, 'Honored': 5, 'Revered': 6, 'Exalted': 7}

# Vendors inside Alterac Valley, which the service list leaves out.
VENDOR_SIDES = {'Gaelden Hammersmith': 'Alliance', 'Svalbrad Farmountain': 'Alliance', 'Lana Thunderbrew': 'Alliance',
                'Grunnda Wolfheart': 'Horde', 'Zora Guthrek': 'Horde', 'Grelkor': 'Horde'}


def honor(n):
    return '{:,} Honor'.format(n)


def premier_sources(items):
    """{item ID: source} for every piece of Forever's own PvP gear."""
    sides, blues, out = {}, {}, {}
    for item in items.values():
        found = TITLED.match(item['name'])
        if found:
            sides[found[2].split()[0]] = 'Alliance' if found[1] in ALLIANCE_TITLES else 'Horde'
        elif item['name'].startswith('Premier ') and item['restrictions'].get('classes'):
            slot = item['slot'][8:].replace('ROBE', 'CHEST')
            blues[item['name'].split()[1], slot] = item['name']
    for item in items.values():
        key, name, slot = item['id'], item['name'], item['slot'][8:]
        rank = None
        found = TITLED.match(name)
        if key in RANK_ITEMS:
            side, rank, price = RANK_ITEMS[key]
            shop, note = 'rank', 'Needs PvP rank %d. Costs %s.' % (rank, price)
        elif found:
            family = found[2].split()[0]
            side, shop = sides[family], 'armor'
            _, _, _, seal, rank, price = ARMOR[slot]
            note = 'Needs PvP rank %d. Buy the blue %s first, then a Premier Emboldened %s Seal (%s) turns it into this.' % (
                rank, blues.get((family, slot.replace('ROBE', 'CHEST')), 'version'), seal, honor(price))
        elif name.startswith(("Premier Grand Marshal's", "Premier High Warlord's")):
            side, shop, rank = 'Alliance' if 'Grand' in name else 'Horde', 'weapon', 14
            price = ('22,500 Honor and 20 Alterac Valley marks' if slot == '2HWEAPON' else
                     '10,500 Honor and 10 Darkspear Islands marks' if slot in ('SHIELD', 'HOLDABLE') else
                     '12,000 Honor and 10 Darkspear Islands marks')
            note = 'Needs PvP rank 14. Costs %s.' % price
        elif name.startswith('Premier ') and name.split()[1] in sides:
            side, shop = sides[name.split()[1]], 'armor'
            cost, marks, field = ARMOR[slot][:3]
            note = 'No PvP rank needed. Costs %s and %d %s marks.' % (honor(cost), marks, field)
        else:
            continue
        vendor, npc, uimap, x, y, zone = VENDORS[side, shop]
        out[str(key)] = {'id': 'pvp:%d' % key, 'item': key, 'type': 'pvp', 'faction': side, 'npc': npc, 'map': uimap,
                         'x': x, 'y': y, 'zone': zone, 'note': note, 'evidence': 'published-table',
                         'name': vendor + (' (PvP rank %d)' % rank if rank else '')}
        if rank:
            out[str(key)]['rank'] = rank
    return out


def reputation_sources(item):
    """The reputation sources a battleground reputation item should have."""
    found = re.match(r'^Requires (.+) - (\w+)', item['restrictions'].get('text', ''))
    if not found or found[1] not in REPUTATIONS or found[2] not in STANDINGS:
        return []
    names = [found[1]]
    sold = {s.split(':')[1] for s in item['sourceIDs'] if s.startswith('vendor:')}
    other = SISTER.get(found[1])
    if other and str(REPUTATIONS[other][3]) in sold:
        names.append(other)
    out = []
    for name in names:
        faction, side, vendor, npc, uimap, x, y, zone = REPUTATIONS[name]
        s = {'id': 'reputation:%d%s' % (item['id'], '' if name == found[1] else ':' + str(faction)), 'item': item['id'],
             'type': 'reputation', 'name': '%s (%s)' % (name, found[2]), 'reputation': faction,
             'standing': STANDINGS[found[2]], 'faction': side, 'map': uimap, 'x': x, 'y': y, 'zone': zone,
             'note': 'Sold by %s.' % vendor, 'evidence': 'client'}
        if npc:
            s['npc'] = npc
        out.append(s)
    return out


def vendor_sides():
    """{vendor name: the only faction that can buy there}, from QuestServiceData.lua."""
    seen = {}
    text = (ROOT/'QuestServiceData.lua').read_text(encoding='utf-8')
    for name, side in re.findall(r'\{ "((?:[^"\\]|\\.)*)", \d+, [\d.]+, [\d.]+, "(A|H|AH)"', text):
        seen.setdefault(name.replace('\\"', '"'), set()).add(side)
    out = {name: {'A': 'Alliance', 'H': 'Horde'}[min(sides)] for name, sides in seen.items() if sides in ({'A'}, {'H'})}
    out.update(VENDOR_SIDES)
    return out


def apply(ref, sides=None):
    items, sources = ref['items'], ref['sources']

    def drop(sid):
        source = sources.pop(sid, None)
        if source:
            item = items[str(source['item'])]
            item['sourceIDs'] = [s for s in item['sourceIDs'] if s != sid]

    def put(source):
        sources[source['id']] = source
        ids = items[str(source['item'])]['sourceIDs']
        if source['id'] not in ids:
            ids.append(source['id'])

    premier = premier_sources(items)
    counts = {'premier': len(premier), 'old rank gear': 0, 'reputation': 0, 'vendor sides': 0}
    for sid, source in list(sources.items()):
        if source['type'] == 'pvp' and str(source['item']) not in premier:
            for other in list(items[str(source['item'])]['sourceIDs']):
                if other == sid or other in sources and sources[other].get('npc') in OLD_VENDORS:
                    drop(other)
            counts['old rank gear'] += 1
    for sid, source in list(sources.items()):
        if source['type'] != 'pvp' and source.get('npc') in OLD_VENDORS:
            drop(sid)
    for source in premier.values():
        put(source)
    for item in items.values():
        for source in reputation_sources(item):
            put(source)
            counts['reputation'] += 1
        text = re.match(r'^Requires (.+ - \w+)$', item['restrictions'].get('text', ''))
        plain = sources.get('reputation:%d' % item['id'])
        if plain and text and plain['name'].startswith('Faction '):
            plain['name'] = '%s (%s)' % tuple(text[1].rsplit(' - ', 1))
        # The database also lists a vendor's own wares as drops of that vendor.
        for sid in list(item['sourceIDs']):
            source = sources[sid]
            if source['type'] == 'creature' and 'vendor:%s:%d' % (source.get('npc'), item['id']) in sources:
                drop(sid)
    sides = vendor_sides() if sides is None else sides
    for source in sources.values():
        if source['type'] == 'vendor' and source['name'] in sides:
            source['faction'] = sides[source['name']]
            counts['vendor sides'] += 1
    return counts
