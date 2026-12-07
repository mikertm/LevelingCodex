"""ItemBookData.lua: the Item Book's list (Loot > Item Book), from the Forever client's tables.

Every consumable, and every other item with a "Use:" effect (gear, devices, pets, mounts, holiday
toys, runes), with its name, icon, quality, required level, a category and the game's own effect
text rendered from its spells (the same renderer gamedata.py uses for talents). Recipes, quest
items, keys and test or deprecated items are left out.

    python tools/itemdata.py            # rewrite ItemBookData.lua from the cached tables
    python tools/itemdata.py --check    # fail when ItemBookData.lua is stale

The tables come from `python tools/gamedata.py fetch` (tools/.cache/<build>).
"""
import argparse
import collections
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gamedata as G  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "ItemBookData.lua")

# Category codes (ItemBook.lua's CATS names them).
SUBCLASS = {
    ("0", "1"): "potion", ("0", "2"): "elixir", ("0", "3"): "flask", ("0", "4"): "scroll",
    ("0", "5"): "food", ("0", "6"): "enhance", ("0", "7"): "bandage", ("0", "0"): "device",
    ("0", "14"): "device", ("7", "2"): "device", ("7", "3"): "device", ("15", "4"): "device",
    ("15", "5"): "mount", ("15", "2"): "pet", ("15", "3"): "holiday",
}
# A name says it better than a stray subclass ("Other" holds many potions).
BY_NAME = [
    (r"\bFlask of\b", "flask"), (r"\bElixir\b", "elixir"), (r"\b(Potion|Draught)\b", "potion"),
    (r"^Scroll of\b", "scroll"), (r"\bBandage\b", "bandage"),
    (r"\b(Sharpening Stone|Weightstone|Wizard Oil|Mana Oil|Armor Kit)\b", "enhance"),
]
KEEP_CLASSES = {"0", "2", "4", "7", "15"}
# Supplies and orders for events, and engraving runes: not things you look up to use.
SKIP_NAME = re.compile(r"^(Waylaid Supplies|Waylaid Crate|Craftsman's Writ|Ensemble:|QA)|Tradeskill Testing")
SKIP_DESC = re.compile(r"Engraving ability", re.I)
# Collection pieces and rune quest parts: nothing to use, only to combine.
SKIP_USE = re.compile(r"^(Combine the Ace through|Combine with \d+ other pieces|Collect the appearances)|"
                      r"Engraving (spell|recipe)|engraving recipe|^Test\b|^NYI|^\?+$", re.I)
# Items with no Use text worth keeping: companions, mounts, books that teach.
KEEP_BARE = re.compile(r"\b(Teaches|Learn|summon|Contains|Guaranteed)\b", re.I)
PET_NAME = re.compile(r"\b(Egg|Carrier|Leash|Collar|Hatchling|Lashling|Whelpling|Cage|Diablo Stone|Explorer's Soul)\b")
PET_TEXT = re.compile(r"summon this companion|Learn to summon an?\b|^Summon [A-Z][\w' ]+$|^Summons? .+ to join you\b|Tame Beast ability also works on", re.I)
MOUNT_TEXT = re.compile(r"summon this mount|Summons and dismisses a rideable|^Summon .*\b(Reins|Gryphon|Wyvern|Horse|Wolf)\b", re.I)
STONES = re.compile(r"\bHealthstone\b|^Mana (Jade|Agate|Citrine|Ruby)$")
CAMP_TEXT = re.compile(r"Campfire nearby|Camp Chest|camping features", re.I)
FIREWORK = re.compile(r"\bFireworks?\b|Shoots a firework", re.I)
MOUNT_NAME = re.compile(r"^(Reins of|Horn of|Whistle of)\b|\bMount$|^Riding Turtle$|^Trainee's|\b(Bridle|Mechanostrider|Ram|Kodo|Raptor|Steed|Charger|Tiger|Saber)\b")
JUNK = re.compile(r"deprecated|deptecated|\btest\b|\[ph\]|^old|^zz|\bqa\b|monster -|\bdebug\b|\bunused\b|"
                  r"\bnpc equip\b|\(old\)|\bdnd\b|^\s*$", re.I)


def ascii_text(s):
    s = (s or "").replace("\r", " ").replace("\n", " ")
    s = s.replace("’", "'").replace("‘", "'").replace("“", '"').replace("”", '"')
    s = s.replace("–", "-").replace("—", " - ")
    s = "".join(ch if 32 <= ord(ch) <= 126 else "" for ch in s)
    return re.sub(r"\s{2,}", " ", s).strip()


def duration_words(text):
    """'3600 sec' / '60 min' / '120 min' read as hours."""
    def mins(m):
        n = int(m.group(1))
        if n >= 60 and n % 60 == 0:
            h = n // 60
            return "%d hour%s" % (h, "" if h == 1 else "s")
        return m.group(0)
    return re.sub(r"\b(\d+) min\b", mins, text)


SOME_CHAIN = re.compile(r"(\d+)((?:\?some<?\d+\[\s*\d+\s*\])+)\[\s*(\d*)\s*\]")
SOME_ANY = re.compile(r"\?some<?\d+\[([^\[\]]*)\](?:\?some<?\d+\[[^\[\]]*\])*\[([^\[\]]*)\]")


def level_values(text):
    """The client's by-level values ('12?some<22[20]?some<32[32][90]') read as '12-90'; other
    by-level choices keep their default (the last branch)."""
    def chain(m):
        nums = [int(m.group(1))] + [int(n) for n in re.findall(r"\[\s*(\d+)\s*\]", m.group(2))]
        if m.group(3):
            nums.append(int(m.group(3)))
        lo, hi = min(nums), max(nums)
        return str(lo) if lo == hi else "%d-%d" % (lo, hi)
    text = SOME_CHAIN.sub(chain, text)
    return SOME_ANY.sub(lambda m: m.group(2), text)


def enchant_text(text):
    """An enchant's numbers ($ec1) live in a table the cache doesn't have: say it without them."""
    text = re.sub(r"\s*Only usable on items level \$ec\w+ and above\.", "", text)
    text = re.sub(r" by \+?\$ec\d", "", text)
    text = re.sub(r"to give \+?\$ec\d (additional )?", "to give more ", text)
    return re.sub(r"\+?\$ec\d\s*", "", text)


def zero_words(text):
    """Values the client's data leaves at 0 (a missing effect or period) read as words."""
    text = re.sub(r" by 0\.", ".", text)
    text = re.sub(r"\bgain 0 ", "gain ", text)
    return re.sub(r"\bper 0 sec\b", "every few seconds", text)


def clean_effect(text):
    text = re.sub(r"\$@spell(tooltip|icon|aura)\d+", " ", text)
    text = level_values(text)
    text = re.sub(r"\|c\w+:|\|c[0-9a-fA-F]{8}|\|r", "", text)
    text = re.sub(r"\bin a 0 yards? radius", "nearby", text)
    text = level_values(G.tip_text(text))
    text = re.sub(r"\|c\w+:|\|c[0-9a-fA-F]{8}|\|r", "", text)
    return ascii_text(duration_words(zero_words(text)))


def build(build_id):
    T = G.Tables(os.path.join(G.CACHE, build_id))
    S = G.Spells(T)
    item = {r["ID"]: r for r in T.Item}
    effect = {r["ID"]: r for r in T.ItemEffect}
    uses = collections.defaultdict(list)
    for r in T.ItemXItemEffect:
        e = effect.get(r["ItemEffectID"])
        if e and e["TriggerType"] == "0" and e["SpellID"] not in ("", "0"):
            uses[r["ItemID"]].append((int(e["LegacySlotIndex"] or 0), e["SpellID"]))
    rows = []
    for r in T.ItemSparse:
        iid = r["ID"]
        it = item.get(iid)
        if not it or it["ClassID"] not in KEEP_CLASSES:
            continue
        spells = [s for _, s in sorted(uses.get(iid, []))]
        if it["ClassID"] != "0" and not spells:
            continue
        name = ascii_text(r["Display_lang"])
        if not name or JUNK.search(name):
            continue
        desc = ascii_text(r["Description_lang"])
        if SKIP_NAME.search(name) or SKIP_DESC.search(desc):
            continue
        texts = []
        for sid in spells:
            raw = (S.spell.get(sid) or {}).get("Description_lang") or ""
            t = clean_effect(S.render(sid, None, enchant_text(raw)))
            if not t:
                t = ascii_text(S.name.get(sid) or "")
            if t == "Learning":
                t = ""
            if t and t not in texts:
                texts.append(t)
        use = " / ".join(texts)
        if it["ClassID"] == "0" and not texts and not desc:
            continue  # nothing to read or search: a placeholder
        if SKIP_USE.search(use) or use == name:
            continue
        if not texts and not (KEEP_BARE.search(desc) or PET_NAME.search(name) or MOUNT_NAME.search(name)):
            continue  # nothing to use: a token, a letter, a medal
        cat = SUBCLASS.get((it["ClassID"], it["SubclassID"]))
        if it["ClassID"] in ("2", "4"):
            cat = "gear"
        if it["ClassID"] == "0" and cat in (None, "device") and re.search(r"\bPoison\b", name):
            cat = "poison"
        if (cat is None or it["ClassID"] == "15") and MOUNT_NAME.search(name):
            cat = "mount"
        if cat in (None, "device") and re.search(r"Well Fed|remain seated while eating", use):
            cat = "food"
        if cat in (None, "device", "gear") and STONES.search(name):
            cat = "potion"
        if cat in (None, "device") and CAMP_TEXT.search(use):
            cat = "camp"
        if cat in (None, "device") and FIREWORK.search(name + " " + use):
            cat = "holiday"
        if cat is None and re.search(r"^Permanently (adds|enchant)", use):
            cat = "enhance"
        if cat in (None, "device") and (PET_TEXT.search(use) or PET_TEXT.search(desc) or (not texts and PET_NAME.search(name))):
            cat = "pet"
        if cat in (None, "device", "pet") and (MOUNT_TEXT.search(use) or MOUNT_TEXT.search(desc)):
            cat = "mount"
        if cat == "mount" and not texts:
            texts = ["Teaches you to ride this mount."]
        if cat == "pet" and not texts and not desc:
            texts = ["Teaches you to summon this companion."]
        if cat in (None, "device") or it["ClassID"] == "0":
            for pat, c in BY_NAME:
                if re.search(pat, name):
                    cat = c
                    break
        rows.append({
            "id": int(iid), "name": name, "icon": S.icons.get(it["IconFileDataID"]) or "inv_misc_questionmark",
            "q": int(r["OverallQualityID"] or 1), "lvl": int(r["RequiredLevel"] or 0), "cat": cat or "other",
            "use": " / ".join(texts), "desc": desc,
        })
    # One entry per name: Forever's later copies (quest rewards, bound versions) share the name and effect,
    # and the auction house searches by name anyway. The lowest ID is the original.
    rows.sort(key=lambda x: x["id"])
    seen, out = set(), []
    for x in rows:
        if x["name"] in seen:
            continue
        seen.add(x["name"])
        out.append(x)
    return out


def lua_str(s):
    return G._lua_str(s)


def render(rows, build_id):
    out = ["-- Generated by tools/itemdata.py from the Forever client's tables. Do not edit by hand.",
           "-- ns.itemBook.items = { { id, name, icon, quality, requiredLevel, category, useText, description } }",
           "local _, ns = ...", "", "ns.itemBook = ns.itemBook or {}",
           "ns.itemBook.build = %s" % lua_str(build_id), "ns.itemBook.items = {"]
    for x in rows:
        out.append("{%d,%s,%s,%d,%d,%s,%s,%s}," % (x["id"], lua_str(x["name"]), lua_str(x["icon"]), x["q"], x["lvl"],
                                                  lua_str(x["cat"]), lua_str(x["use"]), lua_str(x["desc"])))
    out.append("}")
    return "\n".join(out) + "\n"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true")
    ap.add_argument("--build")
    a = ap.parse_args()
    build_id = a.build or json.load(open(G.REF, encoding="utf-8"))["build"]
    if not os.path.isdir(os.path.join(G.CACHE, build_id)):
        sys.exit("no cached tables for build %s: run python tools/gamedata.py fetch --build %s" % (build_id, build_id))
    text = render(build(build_id), build_id)
    if a.check:
        old = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if old != text:
            sys.exit("ItemBookData.lua is stale: run python tools/itemdata.py")
        print("ItemBookData.lua is up to date")
        return 0
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("wrote ItemBookData.lua (%d items)" % text.count("\n{"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
