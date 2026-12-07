"""Write GoldFarmSpots.lua: where each gold farm's mobs, veins, herbs or fish pools spawn.

    python -I tools/farmspots.py          (writes GoldFarmSpots.lua)
    python -I tools/farmspots.py --check  (fails if it is out of date)

For every farm in GoldFarmData.lua: the cached quest database Forever records (questfacts) of the
creatures whose names match the farm's patterns below (and whose levels meet the farm's, one level
of slack), or of the objects (veins, herbs, pools) a gathering farm names, on the farm's zones.
Their spawns are gathered into the busiest spots (a 3 x 3 block of 5% squares around the busiest
square, its points' centre, then the next), up to SPOTS a zone with MIN_POINTS spawns or more.
Elites, rare elites, bosses and rares (any rank) are left out: they aren't the farm's pulls.
Auction Codex > Farms' Show the way leads the arrow to the closest spot, then the next.
"""
import argparse
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from questfacts import ZONES, entity, lua_reader, record  # noqa: E402

from lupa.lua51 import LuaRuntime  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "GoldFarmSpots.lua"
SPOTS = 4
MIN_POINTS = 3

# Name patterns (whole words, case kept) of each farm's mobs or nodes. Our own choice per farm,
# following GoldFarmData.lua's name, where and note (e.g. the Blackrock grunts and outrunners,
# not the elites).
MOBS = {
    "goretusk": ["Goretusk"],
    "venture-barrens": ["Venture Co."],
    "dalaran-protectors": ["Dalaran Protector", "Dalaran Apprentice", "Dalaran Mage"],
    "defias-westfall": ["Defias Looter", "Defias Pillager"],
    "blackrock-redridge": ["Blackrock Grunt", "Blackrock Outrunner"],
    "baeldun": ["Bael'dun"],
    "durnholde": ["Syndicate"],
    "nightbane": ["Nightbane"],
    "angerfang": ["Dragonmaw"],
    "kurzen": ["Kurzen"],
    "raptors-stv": ["Stranglethorn Raptor", "Lashtail Raptor"],
    "venture-stv": ["Venture Co."],
    "sparkleshell": ["Sparkleshell"],
    "syndicate-alterac": ["Syndicate"],
    "jaguars": ["Swamp Jaguar", "Shadow Panther"],
    "burning-exiles": ["Burning Exile"],
    "thundering-exiles": ["Thundering Exile"],
    "cresting-exiles": ["Cresting Exile"],
    "rock-elementals": ["Rock Elemental"],
    "mudrock": ["Mudrock"],
    "howlers": ["Longtooth"],
    "gordunni": ["Gordunni"],
    "rocs": ["Roc"],
    "steeljaw": ["Steeljaw"],
    "owlbeasts-hinterlands": ["Owlbeast"],
    "dunemaul": ["Dunemaul"],
    "surf-gliders": ["Surf Glider"],
    "legashi": ["Legashi"],
    "jadefire": ["Jadefire"],
    "tar-lurkers": ["Tar Lurker", "Tar Beast", "Tar Lord", "Tar Creeper"],
    "scorpok": ["Scorpok"],
    "owlbeasts-winterspring": ["Owlbeast", "Winterspring Owl", "Winterspring Screecher"],
    "deadwind-ogres": ["Deadwind"],
    "twilight": ["Twilight"],
}
NODES = {
    "mine-copper": ["Copper Vein"],
    "mine-tin": ["Tin Vein"],
    "mine-iron": ["Iron Deposit"],
    "mine-mithril": ["Mithril Deposit"],
    "mine-thorium": ["Small Thorium Vein", "Rich Thorium Vein"],
    "herb-starter": ["Peacebloom", "Silverleaf", "Earthroot"],
    "herb-briarthorn": ["Briarthorn", "Bruiseweed", "Mageroyal"],
    "herb-kingsblood": ["Kingsblood", "Liferoot", "Wild Steelbloom"],
    "herb-fadeleaf": ["Fadeleaf", "Goldthorn", "Khadgar's Whisker", "Blindweed"],
    "herb-sungrass": ["Sungrass", "Purple Lotus", "Firebloom"],
    "herb-dreamfoil": ["Dreamfoil", "Plaguebloom", "Golden Sansam", "Mountain Silversage"],
    "fish-deviate": ["School of Deviate Fish"],
}
ALIASES = {"hillsbrad": "Hillsbrad", "un'goro crater": "Un'Goro", "stranglethorn vale": "Stranglethorn",
           "barrens": "Barrens", "arathi highlands": "Arathi", "silverpine forest": "Silverpine",
           "elwynn forest": "Elwynn", "swamp of sorrows": "Swamp of Sorrows", "hinterlands": "Hinterlands",
           "redridge mountains": "Redridge", "eastern plaguelands": "Eastern Plaguelands",
           "hillsbrad foothills": "Hillsbrad", "dustwallow marsh": "Dustwallow", "alterac mountains": "Alterac",
           "deadwind pass": "Deadwind Pass", "blasted lands": "Blasted Lands"}


def zones_of(text):
    out = []
    for part in text.replace(" or ", ",").split(","):
        name = part.strip()
        low = name.lower()
        if low.startswith("the "):
            low = low[4:]
        key = ALIASES.get(low)
        if not key:
            key = next((z for z in ZONES if z.lower() == low or low.startswith(z.lower())), None)
        if not key:
            raise SystemExit(f"farmspots: no map for the zone {name!r}")
        out.append((name, ZONES[key]))
    return out


def matches(name, patterns):
    return any(re.search(r"(^|\W)" + re.escape(p) + r"($|\W)", name) for p in patterns)


def farms():
    lua = LuaRuntime(register_eval=False)
    run = lua.eval("function(src, ns) local c = assert(loadstring(src)); c(nil, ns); return ns end")
    ns = run((ROOT / "GoldFarmData.lua").read_text(encoding="utf-8"), lua.table())
    return [{"key": f.key, "zone": f.zone, "kind": f.kind, "lo": f.lo, "hi": f.hi}
            for f in ns.GOLD_FARMS.values()]


def spots(points):
    """The busiest 3 x 3 blocks of 5% squares, centre and count, busiest first."""
    points = list(points)
    out = []
    while points and len(out) < SPOTS:
        cells = {}
        for p in points:
            cells.setdefault((int(p[0] // 5), int(p[1] // 5)), []).append(p)

        def block(c):
            return [p for dx in (-1, 0, 1) for dy in (-1, 0, 1) for p in cells.get((c[0] + dx, c[1] + dy), [])]
        best = max(cells, key=lambda c: (len(block(c)), -c[0], -c[1]))
        near = block(best)
        if len(near) < MIN_POINTS and out:
            break
        x = sum(p[0] for p in near) / len(near)
        y = sum(p[1] for p in near) / len(near)
        out.append((round(x, 1), round(y, 1), len(near)))
        taken = set(map(id, near))
        points = [p for p in points if id(p) not in taken]
    return out


def build():
    lu, read = lua_reader()
    npcs = entity(lu, read, "forever", "npc")
    objects = entity(lu, read, "forever", "object")
    lines = []
    for farm in farms():
        key = farm["key"]
        gather = farm["kind"] != "mobs"
        patterns = (NODES if gather else MOBS).get(key)
        if not patterns:
            raise SystemExit(f"farmspots: no patterns for the farm {key}")
        source = objects if gather else npcs
        _, rows, traces = source
        ids = set(rows.keys())
        if traces is not None:
            ids.update(traces.keys())
        zones = zones_of(farm["zone"])
        found = {area: [] for _, (area, _) in zones}
        names = set()
        for id_ in ids:
            entry = record(source, id_)
            name = entry.get("name") or ""
            if not name or not matches(name, patterns):
                continue
            if not gather:
                if entry.get("rank"):
                    continue  # elites, rares and bosses: not farm pulls (Forever's elite Dragonmaw by Angerfang)
                lo, hi = entry.get("minLevel") or 0, entry.get("maxLevel") or 0
                if hi < farm["lo"] - 1 or lo > farm["hi"] + 1:
                    continue
            for area, coords in (entry.get("spawns") or {}).items():
                if area not in found:
                    continue
                for xy in coords.values():
                    if xy and xy.get(1) is not None and xy[1] >= 0:
                        found[area].append((xy[1], xy[2]))
                        names.add(name)
        rows_out = []
        for zone_name, (area, ui_map) in zones:
            for x, y, n in spots(found[area]):
                rows_out.append(f"{{ {ui_map}, {x:g}, {y:g}, {n} }}")
        if not rows_out:
            raise SystemExit(f"farmspots: no spawns for the farm {key}")
        lines.append(f'  ["{key}"] = {{ {", ".join(rows_out)} }}, -- {", ".join(sorted(names))}')
    return "\n".join([
        "-- Generated by tools/farmspots.py from the quest database Forever records: where each gold",
        "-- farm's mobs or nodes spawn, ns.GOLD_FARM_SPOTS[key] = { { uiMap, x, y, spawns }, ... } (the",
        "-- busiest spots of each zone first). Do not edit by hand: rerun the tool.",
        "local _, ns = ...",
        "ns.GOLD_FARM_SPOTS = {",
        *lines,
        "}",
        "",
    ])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    text = build()
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            raise SystemExit("GoldFarmSpots.lua is out of date: run python -I tools/farmspots.py")
        print("GoldFarmSpots.lua is up to date")
        return
    OUT.write_text(text, encoding="utf-8", newline="\n")
    print(f"wrote {OUT.name}")


if __name__ == "__main__":
    main()
