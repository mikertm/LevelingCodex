"""Loot the pinned quest database doesn't know: the raids opened in December 2026 (boss drops, Tier 1
and its tokens) and the drops Forever added to dungeon bosses and rares.

    python3 -I tools/newloot.py make --tips FILE... --cache DIR

writes tools/reference/loot-new.json (committed) from the hand-written tables below, item tooltips
(JSON files {item ID: the tooltip service's answer}) and the client's Item.csv in DIR.
tools/lootdata.py's `resolve` and `build` put that file into loot.json with `add_new`.
Raid lists: published loot tables, checked against each tooltip's "Dropped by" line.
"""
import argparse
import collections
import html
import json
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'tools/reference/loot-new.json'
# The map ID (GetInstanceInfo) of each raid; the two new ones aren't known yet.
RAID_INSTANCE = {"Onyxia's Lair": 249}

# {raid: {boss: "item; item"}}; "trash" = any enemy in the raid.
RAIDS = {
    "Onyxia's Lair": {
        "Onyxia":
            "Eskhandar's Collar; Regent's Veil; Sapphiron Drape; Black Court Bindings; Bracers of Royal "
            "Authority; Grips of Influence; Sash of the Broodmother; Prestor's Stride; Ring of Binding; Shard "
            "of the Scale; Deathbringer; Deceit; Key to the Kingdom; Matron's Call; Vis'kag the Bloodletter; "
            "Ancient Cornerstone Grimoire; Dragonslayer's Javelin",
    },
    "The Barrow Deeps": {
        "Chillhowl":
            "Crown of the Hollow Queen; Auroral Epaulets; Eskhandar's Pelt; Deepwell Armguards; Chillhowl's "
            "Dominion; Winterhide Cinch; Legguards of Bitter Cold; Snowrunners; Deepscar Knucklebreaker; "
            "Crystalstring Hornbow",
        "Elder Tangleclaw":
            "Crown of the Blackmaw; Skyhowl Spaulder; Omenfur Pelt; Hands of the Ancestors; Warbelt of the "
            "Wildlord; Greatbear Legguards; Earthshaker Sabatons; Blackmaw Chopper; The Tangleclaw; Totem of "
            "Elders",
        "Khalith the Dreadspinner":
            "Mask of the Dreadmother; Twin Fang Mantle; Gravesilk Mantle; Scarletfang Vest; Venomclasp "
            "Gauntlets; Webwoven Sash; Dreadspun Legwraps; Broodweaver's Sabatons; The Hanging Thread; "
            "Gallowsbough",
        "Well of Sorrow":
            "Moonmist Mask; Riptide Pendant; Breastplate of the Drowned Moon; Manaflow Bracers; Leggings of "
            "Overwhelming Power; Undertow Legplates; Stillwater Striders; Purified Loop; Hexcalibur; Sorrow's "
            "Reflection",
        "Amethrax":
            "Crystalheart Skullcap; Garb of Endless Gleam; Vambraces of Echoing Stone; Gemcutter's Grips; "
            "Cabochon-Stitched Leggings; Talusguard Legplates; Pulsewalker Boots; Ring of Violet Diamonds; "
            "Strataspike; Crystalline Rampart",
        "Del'lynar Songwood":
            "Circlet of Preserved Moments; Bracers of Elsewhere; Gloves of Distant Self; Songwood Grasps; "
            "Flickerstep Treads; Paradox Band; The Uncertain Circle; Inverted Stopwatch; Parallax; Riftbite",
        "Ravus and Darlissa":
            "Locket of Forbidden Love; Mantle of Desire; Darlissa's Embrace; Lover's Guile; Waistguard of "
            "Hidden Splendor; Kilt of Eternal Devotion; Sayaadstep Sandals; Footpads of Secret Trysts; Edge "
            "of Obsession; Idol of Primal Attraction",
        "Sonya Darkhallow":
            "Hunter's Trophy; Doomwarden Spaulders; Warden's Resolve; Nightwarden Bindings; Bracers of "
            "Unending Watch; Talons of the Iron Raven; Waistguard of the Inexorable; Footpads of Final "
            "Judgment; Signet of Darkhallow; Quel'Shalla, the Perfect Darkness; Sonya's Darkened Glaive; "
            "Buriza-Do Kyanon",
        "Umbrinoth":
            "Umbrinoth's Heart; Deepburn Mantle; Legion Commander Mantle; Skullforged Pauldrons; Pit Lord "
            "Pauldrons; Pauldrons of Shattered Summits; Drape of the Black March; Demonhide Harness; Doomseer "
            "Breastplate; Warhide Vest; Grips of Tortured Worlds; Mooncrusher Handguards; Felclaw Gauntlets; "
            "Legionmaster's Handgrips; Defiance Waistcord; Darklash Girdle; Fallen World Girdle; Worldbreaker "
            "Belt; Legwraps of Gathering Flame; Left Tusk of Umbrinoth; Right Tusk of Umbrinoth; Drazhuul, "
            "Harvester of Empires; Felbrand; Armplates of Dominion",
        "trash":
            "Rootsilk Cuffs; Ring of Feral Hunger; Ancient Verdict; Barrow Bastion",
    },
    "Hyjal Summit": {
        "Bandalar, Summit Guardian":
            "Dreamcaller's Visage; Mantle of the Greatstag; Drape of the Black Thorn; Vest of the Lightless "
            "Sky; Ironoak Breastplate; Moonwake Bands; Stormroot Bindings; Longwatch Handguards; Starbreaker "
            "Gauntlets; Wildkeeper's Cord; Belt of Fallen Kingdoms; Moonwoven Leggings; Grovewalker Treads; "
            "Rootbreaker Boots; Votive Ring; Seed of Eternity; Bandalar's Grasp; Dreampiercer; Eskhandar's "
            "Left Claw",
        "Ancient of Decay":
            "Hood of Twisted Renewal; Shawl of the Seventh Vision; Mask of Festering Madness; Seed of "
            "Unreason; Decayer's Drape; Robe of Withered Boughs; Blightbark Hauberk; Dynastic Breastplate; "
            "Sporebloom Bracers; Gloves of Unbound Thought; Grips of Fading Life; Cord of Ancient Burden; "
            "Rootbound Girdle; Valiant's Waistguard; Leggings of Forgotten Duty; Kaldorei Resistance "
            "Leggings; Thornrot Treads; Fallen Grove Sabatons; Wyr'raendor, the Rotcleaver; Bulwark of Lost "
            "Seasons",
        "Time-Lost Battalion":
            "Greathelm of the Colossus; Spritewing Mantle; Pauldrons of Zin-Azshari; Astral Veil; Phantom "
            "Commander Cloak; Echoesworn Brigandine; Spiritbound Wristguards; Vaelorian's Clutches; Belt of "
            "Endless Marches; Starcaller Cord; Girdle of Living Granite; Moonscribe Trousers; Legguards of "
            "the Last Stand; Footwraps of the Fallen Watch; Legionstriders; Astraea's Promise; Basaltus' "
            "Seal; Rumination; Wraithfang Knives",
        "Sylvestris Dusksong":
            "Tempestwing Circlet; Roostkeeper's Visage; Shockseed Amulet; Skywarden Pendant; Thundercrest "
            "Pauldrons; Cuirass of the Broken Oath; Aerieguard Breastplate; Kindred Bands; Great-Horn "
            "Gauntlets; Huntmaster's Gauntlets; Belt of Restorative Gales; Girdle of Soothing Winds; Dusksong "
            "Dungarees; Summitrider Footpads; Nighthunt Signet; Eskhandar's Right Claw; Stormwraith's Talon; "
            "Featherstorm Longbow; Libram of the Wild Sky",
        "Old Gloomlurker":
            "Helm of the Murkwatch; Spaulders of Lost Paths; Patient Terror Pauldrons; Shroud of Bygone "
            "Thrones; Robe of Unseen Whispers; Gloomhide Chestguard; Last Seer's Handwraps; Mirewoven Mitts; "
            "Thunderwake Handguards; Suffocating Gauntlets; Belt of Faded Steps; Girdle of the Drowned; "
            "Miststalker Leggings; Boots of Hidden Tracks; Gloomrunner's Ring; Old Gloomlurker Eye; Dreadmire "
            "Hatchet; Wand of Forgotten Wails",
        "Gharalis the Abyssal":
            "Helm of the Empty Vessel; Gharalis' Nightmare; Sunken Spaulders; Pauldrons of the Hollow God; "
            "Specterskin Bracers; Bands of the Abyss; Dawnbloom Bracers; Rothide Handguards; Soulwake "
            "Gauntlets; Cincture of Possession; Stagspeaker Sash; Leggings of Borrowed Flesh; Boots of Gentle "
            "Rain; Monolith Sabatons; Loop of Lingering Echoes; Abysswalker Greathammer; Halberd of Regret; "
            "Totem of The Undergrove",
        "Kathris the Haunted":
            "Phantomspeaker Mask; Whisperchain Amulet; Tunic of the Restless; Shackles of Lost Sisters; "
            "Vambraces of Bound Spirit; Legplates of Mourning; Shriekstep Slippers; Soulrip Staff",
        "Anara Chillwind":
            "Crown of the Crescent Hunt; Moon Guard Warhelm; Oath of Elune; Shoulders of the First Priestess; "
            "Robe of Veiled Stars; Starshaper Vestments; Convergence Plate; Astral Bindings; Gauntlets of "
            "Lunar Resolve; Moonsplitter Cord; Shattering Star Girdle; Starfall Leggings; Moonstep Slippers; "
            "Phasewalkers; Ring of Last Light; Prism of Duality; Eventide Blade; Starlight Throwing Knives; "
            "Wand of Pale Light",
        "Elder Minderel":
            "Headdress of Enduring Faith; Cowl of Winter's Grace; Helm of the Unbreakable; Great Bear's Mark; "
            "Frozen Shoulderpads; Shroud of Vitality; Vest of Unshackled Beasts; Chain of the Dark Elder; "
            "Wildfang Chainmail; Dreamsap Wristguards; Snowdrift Bindings; Bearclaw Bracers; Waistband of "
            "Ala'ro; Leggings of the White Summit; Blackthorne Boots; Foreststalker Treads; Froststride "
            "Sabatons; Beastbreaker; Fang of the Forlorn",
        "Tracker Stillwind":
            "Crown of Vigilance; Spaulders of the King's Hunt; Cloak of the Unerring; Stillwind's Bindings; "
            "Godhunter Grips; Primeval Beast Girdle; Wildweave Pants; Yjn'raathma, Sword of the Still Wind",
        "Council of Thorns":
            "Starsong Circlet; Vanguard Greathelm; Cloak of the Verdant Conclave; Bracers of Natural Order; "
            "Gloves of Flourishing Grace; Grovemender's Cinch; Chaps of Faded Reverie; Nightsaber Leggings; "
            "Leggings of Ancient Council; Legplates of Predatory Instinct; Footwraps of Serenity; Ashleaf "
            "Treads; Footpads of the Sisterhood; Rootbinder's Boots; Direclaw Greaves; Ring of Root and Star; "
            "Astralthorn Dagger; Sacred Glade Talwar; Idol of the Wild Court",
        "Nythus the Dreambound":
            "Gorget of Remorse; Dreamless Sky Epaulets; Drake Root Pauldrons; Dreambound Husk; Warplate of "
            "Burden; Sky-Shorn Bracers; Dream Prison Shackles; Gloves of Bitter Service; Lucid Slumber "
            "Leggings; Boots of Emerald Lightning; Band of the Bound Wyrm; Bark of the Scale; Secare'alas, "
            "Edge of Shattering Skies; Despair's End; Twisted Bough of the World Tree",
        "The Wild King":
            "Thaloruun, Crown of the Wild King; King's Covenant; Mantle of Malignant Ascension; Final Bloom "
            "Spaulders; Cloak of Wild Majesty; Ritualforged Breastplate; Bracers of the Unmade King; Bracers "
            "of Borrowed Power; Gloves of Stolen Divinity; Mortal King Legguards; Band of Fallen Ambition; "
            "Darkened Apotheosis Signet; Wild God's Blessing; Wild God's Favor; Amalgamation Splitter; "
            "Sorlandris, Branch of a Thousand Shapes; Temerabor, Greatsword of Reckoning; Worldspine Maul",
        "trash":
            "Howling Peak Helm; Springtide Sash; Frost Giant Belt; Overgrowth Leggings; Nordrassil's Ward; "
            "Dream's Divide",
    },
}

# Tier 1: token word, class and the item IDs in SLOTS_T1's order. The game also has an older copy of
# every piece under the same name (IDs 2738xx-2739xx, item level 60): not these.
SLOTS_T1 = ('Helm', 'Pauldrons', 'Chestguard', 'Gloves', 'Leggings', 'Boots')
TIER1 = (
    ('Harbinger', 'WARRIOR', (280910, 280909, 280908, 280905, 280907, 280906)),
    ('Harbinger', 'WARRIOR', (280904, 280903, 280902, 280899, 280901, 280900)),
    ('Sentinel', 'PALADIN', (280936, 280935, 280934, 280931, 280933, 280932)),
    ('Sentinel', 'PALADIN', (280937, 280942, 280941, 280938, 280940, 280939)),
    ('Sentinel', 'PALADIN', (280930, 280929, 280928, 280925, 280927, 280926)),
    ('Warden', 'HUNTER', (280898, 280897, 280896, 280893, 280895, 280894)),
    ('Sentinel', 'ROGUE', (280877, 280876, 280879, 280875, 280872, 280878)),
    ('Sentinel', 'PRIEST', (280918, 280917, 280912, 280913, 280915, 280914)),
    ('Sentinel', 'PRIEST', (280924, 280923, 280919, 280920, 280922, 280921)),
    ('Harbinger', 'SHAMAN', (280951, 280944, 280950, 280949, 280947, 280945)),
    ('Harbinger', 'SHAMAN', (280957, 280956, 280955, 280952, 280954, 280953)),
    ('Harbinger', 'SHAMAN', (280963, 280962, 280961, 280958, 280960, 280959)),
    ('Warden', 'MAGE', (280455, 280454, 280450, 280451, 280453, 280452)),
    ('Harbinger', 'WARLOCK', (280887, 280882, 280883, 280888, 280886, 280889)),
    ('Warden', 'DRUID', (280977, 280976, 280974, 280965, 280971, 280967)),
    ('Warden', 'DRUID', (280986, 280987, 280988, 280991, 280989, 280990)),
    ('Warden', 'DRUID', (280998, 280999, 281000, 281003, 281001, 281002)),
    ('Warden', 'DRUID', (280992, 280993, 280994, 280997, 280995, 280996)),
)
# Each token: the boss, the raid, the quest that trades it in and the dungeon items it wants.
TOKENS = {
    'Helm': ('Onyxia', "Onyxia's Lair", 'The Eyes of the Spire',
             'Eye of Blackhand (Rend) and Eye of Drakkisath (Drakkisath), Upper Blackrock Spire'),
    'Pauldrons': ('Kathris the Haunted', 'Hyjal Summit', 'The Weight of the World',
                  'Mantle of the Grand Crusader (Balnazzar) and Shattered Pauldron of Rivendare (Baron Rivendare), Stratholme'),
    'Chestguard': ('The Wild King', 'Hyjal Summit', 'Heart of Flesh, Heart of Stone',
                   "Direhorn Matriarch's Heart and Stone Heart of the Watcher, the Shaper's Terrace"),
    'Gloves': ('Ravus and Darlissa', 'The Barrow Deeps', 'Blood Pact', "Blood of Immol'thar (Immol'thar), Dire Maul West"),
    'Leggings': ('Sonya Darkhallow', 'The Barrow Deeps', 'A Kingly Tribute',
                 "Crown Jewels of Eldre'Thalas (the Tribute chest), Dire Maul North"),
    'Boots': ('Tracker Stillwind', 'Hyjal Summit', 'The Path of Frost',
              "Everfrost Sample (Ras Frostwhisper) and Gandling's Signet Ring (Darkmaster Gandling), Scholomance"),
}

# Bosses in neither the client's encounter list nor the Codex's guides.
EXTRA_BOSSES = {'Verek': 230, 'Grizzle': 230, 'Mushgog': 429, 'Skarr the Unbreakable': 429, 'The Razza': 429,
                'Sergeant Bly': 209, 'Ruuzlu': 209, 'Zerillis': 209, 'Sandarr Dunereaver': 209}


def simple(name):
    return re.sub('[^a-z0-9]', '', name.lower())


def raid_source(raid, boss, item, **extra):
    s = {'id': 'drop:%s:%s:%s' % (simple(raid), simple(boss), item), 'item': int(item), 'raid': True,
         'type': 'raidTrash' if boss == 'trash' else 'boss', 'name': 'Enemies in ' + raid if boss == 'trash' else boss,
         'zone': raid, 'dungeon': raid, 'evidence': 'published-table'}
    if raid in RAID_INSTANCE:
        s['instance'] = RAID_INSTANCE[raid]
    s.update(extra)
    return s


def raid_entrances():
    """{raid: where to walk in}, from the Codex's raid guides (QuestRaidData.lua)."""
    from gamedata import load_lua_global
    from questroute import ROUTES
    found = {}
    for section in load_lua_global(ROUTES, 'LevelingCodexQuests')['ALLIANCE']['sections']:
        for step in section.get('steps', []) if section.get('raid') else []:
            if step.get('type') == 'dungeon' and step.get('map'):
                found[section.get('instance') or section['title']] = {
                    'map': step['map'], 'x': step['x'], 'y': step['y'],
                    'locationKind': 'entrance', 'locationEvidence': 'Codex raid guide'}
    return found


def drop_places():
    """{boss: dungeon place} and {rare or elite: outdoor place}."""
    from gamedata import load_lua_global
    from lootdata import dungeon_entrances
    from questroute import ROUTES
    routes = load_lua_global(ROUTES, 'LevelingCodexQuests')
    entrances = dungeon_entrances(routes)
    forever = json.loads((ROOT/'tools/reference/forever.json').read_text(encoding='utf-8'))['quests']
    titles, bosses = {}, {}
    for faction in ('ALLIANCE', 'HORDE'):
        for section in routes[faction]['sections']:
            if section.get('category') == 'dungeon' and section.get('instanceID'):
                instance = section['instanceID']
                titles.setdefault(instance, section['title'])
                for boss in section.get('bosses') or []:
                    bosses.setdefault(re.sub(r'\s*\(.*', '', boss['name']), instance)
    for key, one in forever['instances'].items():
        for encounter in one['encounters']:
            if int(key) in entrances:
                bosses.setdefault(encounter[1], int(key))
    bosses.update(EXTRA_BOSSES)
    dungeons = {}
    ref = json.loads((ROOT/'tools/reference/loot.json').read_text(encoding='utf-8'))
    for s in ref['sources'].values():
        if s.get('dungeon') and s.get('instance'):
            titles[s['instance']] = s['dungeon']
    for boss, instance in bosses.items():
        title = titles[instance]
        dungeons[boss] = dict(entrances[instance], type='boss', instance=instance, dungeon=title, zone=title)
    outdoor = {}
    text = (ROOT/'QuestDangerData.lua').read_text(encoding='utf-8')
    for uimap, block in re.findall(r'\[(\d+)\] = \{\n(.*?)\n  \}', text, flags=re.S):
        for name, low, kind, x, y in re.findall(
                r'\{ "((?:[^"\\]|\\.)*)", (\d+), \d+, "([^"]+)", "[^"]*", spots = \{ ([\d.]+), ([\d.]+)', block):
            outdoor.setdefault(name, {'type': 'rare' if 'rare' in kind else 'creature', 'map': int(uimap), 'x': float(x), 'y': float(y),
                                      'zone': forever['maps'][uimap]['name'], 'requiredLevel': max(1, int(low) - 3)})
    return dungeons, outdoor


def make(tips, client):
    from lootdata import SLOTS, ascii_text, parse_tooltip
    ref = json.loads((ROOT/'tools/reference/loot.json').read_text(encoding='utf-8'))
    old = {k: v for k, v in ref['items'].items() if v.get('evidence') != 'new-loot'}
    by_name = collections.defaultdict(list)
    for key, tip in tips.items():
        if 'tooltip' in tip:
            by_name[simple(tip['name'])].append(key)
    for key, item in old.items():
        if key not in tips and item.get('quality', 0) >= 3:
            by_name[simple(item['name'])].append(key)
    items, sources, problems, skipped = {}, {}, [], collections.Counter()

    def add(key, source):
        key = str(key)
        if key not in old and key not in items:
            row = client.get(key)
            if not row or int(row['InventoryType']) not in SLOTS or int(row['ClassID']) not in (2, 4):
                return False
            item = parse_tooltip(int(key), tips[key], {
                'slot': SLOTS[int(row['InventoryType'])], 'classID': int(row['ClassID']), 'subclassID': int(row['SubclassID']),
                'icon': tips[key].get('icon'), 'level': 0, 'requiredLevel': 0})
            if item['requiredLevel'] > 60:
                return False
            item.update(evidence='new-loot', sourceIDs=[])
            items[key] = item
        sources[source['id']] = source
        return True

    raid_items, entrances = set(), raid_entrances()
    problems += ['no entrance for ' + raid for raid in RAIDS if raid not in entrances]
    for raid, bosses in RAIDS.items():
        for boss, names in bosses.items():
            for name in names.split('; '):
                found = by_name[simple(name)]
                if len(found) != 1 or not add(found[0], raid_source(raid, boss, found[0], **entrances.get(raid, {}))):
                    problems.append('%s: %s matches %s' % (boss, name, found))
                raid_items.update(found)
    for token, cls, ids in TIER1:
        for slot, key in zip(SLOTS_T1, ids):
            boss, raid, quest, wants = TOKENS[slot]
            source = raid_source(raid, boss, key, **entrances.get(raid, {}), note='Trade the Corrupted %s of the %s in to Loren Ravenlock in Mount Hyjal (68.6, 47.6) '
                                 '(quest: %s) with %s.' % (slot, token, quest, wants))
            source['name'] = 'Corrupted %s of the %s from %s' % (slot, token, boss)
            source['id'] = 'tier' + source['id'][4:]
            if not add(key, source) or items[str(key)]['restrictions'].get('classes') != [cls]:
                problems.append('tier piece %s' % key)
    dungeons, outdoor = drop_places()
    for key, tip in sorted(tips.items(), key=lambda kv: int(kv[0])):
        found = re.search('Dropped by: ([^<]+)', tip.get('tooltip', ''))
        if not found or key in raid_items or tip.get('quality', 0) < 2 or old.get(key, {}).get('sourceIDs'):
            continue
        boss = ascii_text(html.unescape(found[1]))
        place = dungeons.get(boss) or outdoor.get(boss)
        if not place:
            skipped[boss] += 1
            continue
        add(key, dict(place, id='drop:%s:%s' % (simple(boss), key), item=int(key), name=boss, evidence='tooltip'))
    return {'items': items, 'sources': sources}, problems, skipped


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('command', choices=['make'])
    p.add_argument('--tips', type=Path, nargs='+', required=True)
    p.add_argument('--cache', type=Path, required=True)
    args = p.parse_args()
    from lootdata import atomic_write, read_csv
    tips = {}
    for path in args.tips:
        tips.update(json.loads(path.read_text(encoding='utf-8')))
    client = {r['ID']: r for r in read_csv(args.cache, 'Item')}
    new, problems, skipped = make(tips, client)
    atomic_write(OUT, json.dumps(new, sort_keys=True, indent=0) + '\n')
    for line in problems:
        print('PROBLEM', line)
    print('%d new items, %d sources; %d drops without a known place: %s' % (
        len(new['items']), len(new['sources']), sum(skipped.values()), ', '.join(sorted(skipped))))
    return bool(problems)


if __name__ == '__main__':
    raise SystemExit(main())
