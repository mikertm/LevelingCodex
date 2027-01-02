"""Validate the shipped routes or turn recorder observations into draft steps.

    python tools/questroute.py audit
    python tools/questroute.py import [SavedVariables-file ...]
"""
import argparse
import json
import math
import os
from itertools import product
from pathlib import Path


QUEST_TYPES = {"accept", "complete", "turnin"}
TRAVEL_TYPES = {"goto", "fly", "getfp", "sethearth", "hearth", "boat"}
STEP_TYPES = QUEST_TYPES | TRAVEL_TYPES | {"train", "buy", "use", "grind", "dungeon", "note", "abandon", "collect", "rep"}
STEP_FIELDS = {"type", "bind", "gossip", "item", "useItem", "startItem", "breadcrumb", "quest", "name", "npc", "map", "x", "y", "level", "min", "text",
               "class", "race", "optional", "dungeon", "chain", "forever", "objectives", "objectiveIndex", "flight", "suggest", "also",
               "phase", "uncertain", "guide", "xp", "mobs", "logOnly", "count", "items", "skipOn", "maxLevel",
               "profession", "skill", "ifOnQuest", "ifDone", "unlessDone", "sticky", "points", "nearest", "path", "drop",
               "elite", "recoverNearby", "ifItems", "ifReady", "forQuest", "keepFor", "needs",
               "atSpot", "away", "needRep", "faction", "factionName", "standing", "value", "untilStanding", "untilValue", "per", "itemName", "repeatable"}
ROOT = Path(__file__).resolve().parent.parent
ROUTE = ROOT / "QuestData.lua"
CLASS_ROUTE = ROOT / "QuestClassData.lua"


def route_files():
    """The quest data files in .toc order: QuestData.lua through QuestClassData.lua."""
    names = [line.strip() for line in (ROOT / "LevelingCodex.toc").read_text(encoding="utf-8").splitlines()
             if line.strip() and not line.startswith("#")]
    first, last = names.index(ROUTE.name), names.index(CLASS_ROUTE.name)
    return [ROOT / name for name in names[first:last + 1]]


ROUTES = route_files()


def matches(value, token):
    """A section/step filter: None = everyone, a token, or a list of tokens."""
    return value is None or (token in value if isinstance(value, list) else token == value)


def audit(data, ref, cap=20):
    messages = []

    def fail(where, message):
        messages.append(("QUESTS", "error", f"{where}: {message}"))

    def warn(where, message):
        messages.append(("QUESTS", "warn", f"{where}: {message}"))

    def ascii_text(value):
        return isinstance(value, str) and value.isascii() and all(32 <= ord(c) < 127 for c in value)

    def boss_shape(boss):
        if (not isinstance(boss, dict) or not ascii_text(boss.get("name")) or not ascii_text(boss.get("tip"))
                or set(boss) - {"name", "tip", "npc", "encounter", "optional", "abilities", "skip", "finishName", "targets", "where", "roles"}
                or (boss.get("where") is not None and not (ascii_text(boss.get("where")) and len(boss["where"]) <= 110))
                or boss.get("optional") not in (None, "rare", "optional")):
            return False
        if "skip" in boss and (not boss.get("optional") or not ascii_text(boss["skip"])):
            return False
        if "finishName" in boss and not ascii_text(boss["finishName"]):
            return False
        if "targets" in boss and (not isinstance(boss["targets"], list) or not boss["targets"]
                                  or not all(ascii_text(name) for name in boss["targets"])):
            return False
        # DungeonRoles.lua: every boss has a tank, healer and damage line.
        roles = boss.get("roles")
        if not (isinstance(roles, dict) and set(roles) == {"tank", "heal", "dps"}
                and all(ascii_text(text) and text.strip() and len(text) <= 160 for text in roles.values())):
            return False
        abilities = boss.get("abilities", [])
        return isinstance(abilities, list) and bool(abilities) and all(
            isinstance(ability, list) and len(ability) == 2 and all(ascii_text(text) and text.strip() for text in ability)
            for ability in abilities
        )

    def coord(value):
        return type(value) in (float, int) and 0 <= value <= 100

    game = ref.get("quests")
    if not game:
        return [("QUESTS", "error", "client reference is missing quest data")]
    ids, maps, flights = set(game["ids"]), game["maps"], set(game["flights"])
    # Neutral hubs (Gadgetzan, Everlook, Thorium Point...) have an Alliance and a Horde flight point
    # under one name: keep both and pick the route's faction below.
    nodes = {}
    for node in (game.get("taxi") or {}).values():
        nodes.setdefault(node["name"], []).append(node)
    for faction, route in data.items():
        # Empty Lua tables load as lists: read them as empty maps.
        route = {key: ({} if value == [] else value) for key, value in route.items()}
        route.setdefault("starts", {})
        sections = route.get("sections") or []
        route_quests = {step.get("quest") for section in sections for step in section["steps"] if step.get("quest")}
        known_sections = {section["id"] for section in sections}
        route_sections = {section["id"] for section in sections if not section.get("side")}
        dungeon_ids = {section["id"] for section in sections if section.get("category") == "dungeon"}
        if len(known_sections) != len(sections):
            fail(faction, "duplicate section IDs")
        for race, start in route["starts"].items():
            if not any(s["id"] == start and matches(s.get("start"), race) for s in sections):
                fail(faction, f"{race} start does not match a section")
        for key, extent in route.get("extents", {}).items():
            mapped = maps.get(key, {})
            if extent != [mapped.get("width"), mapped.get("height")]:
                fail(faction, f"map {key} extents differ from the client")

        def check_suggestions(suggestions, section_id, where):
            if not isinstance(suggestions, list) or not suggestions or any(
                not isinstance(target, str) or target not in route_sections or target == section_id
                for target in suggestions
            ):
                fail(where, "suggest must list other leveling section IDs")

        # Encounters each instance's guides list between them: wings that share one instance (the
        # Scarlet Monastery, Dire Maul, Blackrock Spire) each list only their own bosses.
        instance_encounters = {}
        for section in sections:
            for boss in section.get("bosses") or [] if isinstance(section.get("bosses"), list) else []:
                if isinstance(boss, dict) and boss.get("encounter") is not None:
                    instance_encounters.setdefault(section.get("instanceID"), set()).add(boss["encounter"])

        rows, main_rows, alternates = [], [], {}
        for section in sections:
            label = section["id"]
            if not ascii_text(section.get("title")) or not ascii_text(label):
                fail(faction, "section needs an ASCII ID and title")
            if str(section.get("zone")) not in maps:
                fail(label, "unknown section map")
            if type(section.get("verified")) is not bool:
                fail(label, "verified must be a boolean")
            if "alternate" in section and (type(section["alternate"]) is not bool or section.get("side")):
                fail(label, "alternate must be a boolean on a leveling section")
            if "manual" in section and (type(section["manual"]) is not bool or not section.get("alternate")):
                fail(label, "manual must be a boolean on an alternate route")
            category = section.get("category")
            if category is not None and (category not in ("dungeon", "special") or not section.get("side")):
                fail(label, "category must be dungeon or special on a side section")
            if "instanceID" in section and (category != "dungeon" or type(section["instanceID"]) is not int
                                              or section["instanceID"] <= 0):
                fail(label, "instanceID must be a positive instance map ID on a dungeon guide")
            if "instance" in section and (category != "dungeon" or not ascii_text(section["instance"])):
                fail(label, "instance must be the English instance name on a dungeon guide")
            if "links" in section and (not isinstance(section["links"], list) or any(
                    not isinstance(id_, str) or id_ not in known_sections or id_ == label for id_ in section["links"])):
                fail(label, "links must list other guide IDs")
            if "suggest" in section:
                check_suggestions(section["suggest"], label, label)
            start, end = section["levels"]
            if not 1 <= start <= end <= 60:
                fail(label, "section levels must be in order and in 1-60")
            if not section.get("sources"):
                warn(label, "no sources listed")
            if "bosses" in section and (category != "dungeon" or not isinstance(section["bosses"], list) or any(
                    not boss_shape(boss) for boss in section["bosses"])):
                bosses = section["bosses"] if isinstance(section["bosses"], list) else []
                missing = [boss.get("name", "?") for boss in bosses if isinstance(boss, dict) and not boss_shape(boss)]
                fail(label, "invalid boss entries or missing ability notes: " + ", ".join(missing))
            # The instance and its boss encounters, from the client (GetInstanceInfo, ENCOUNTER_END).
            instances = game.get("instances") or {}
            dungeon = instances.get(str(section.get("instanceID")))
            if "instanceID" in section and instances and not dungeon:
                fail(label, f"instance {section['instanceID']} is not a dungeon in the client")
            # A raid (`raid` = its size) may be missing from the client's tables: matched by name then.
            raid = section.get("raid")
            if "raid" in section and (category != "dungeon" or raid not in (10, 20, 40)
                                      or not (section.get("instanceID") or section.get("instance"))):
                fail(label, "raid must be 10, 20 or 40 on a dungeon guide with an instance name or ID")
            if raid and any(not isinstance(boss.get("encounter"), int) for boss in section.get("bosses") or []):
                fail(label, "every raid boss needs its encounter ID")
            if not raid and category == "dungeon" and not section.get("instanceID") and instances:
                warn(label, "no instanceID: entering the dungeon can't open its guide or count its bosses")
            if dungeon and isinstance(section.get("bosses"), list):
                encounters = {id_: name for id_, name in dungeon["encounters"]}
                used = set()
                for boss in section["bosses"]:
                    enc = boss.get("encounter") if isinstance(boss, dict) else None
                    if enc is None:
                        continue
                    if enc not in encounters:
                        fail(label, f"boss {boss.get('name')}: encounter {enc} is not one of {dungeon['name']}'s")
                    if enc in used:
                        fail(label, f"encounter {enc} is listed as more than one boss")
                    used.add(enc)
                listed = instance_encounters.get(section.get("instanceID"), set())
                missing = [name for id_, name in dungeon["encounters"] if id_ not in used and id_ not in listed]
                if missing:
                    warn(label, "the game's encounters not in the boss list: " + ", ".join(missing))
            previous = None
            level = start
            # On a leveling route, a step on another map between two steps on the same map, with no
            # travel step around it, is usually a place built with the wrong map (an x, y without its map).
            mapped = [] if section.get("side") else [
                (i, step) for i, step in enumerate(section["steps"], 1) if step.get("map") is not None]
            for (_, before), (i, step), (_, after) in zip(mapped, mapped[1:], mapped[2:]):
                if (step["map"] != before["map"] and before["map"] == after["map"]
                        and not {before.get("type"), step.get("type"), after.get("type")} & TRAVEL_TYPES
                        and str(step["map"]) in maps and str(before["map"]) in maps):
                    warn(f"{label} step {i}", f"hops to map {step['map']} and back to {before['map']} with no travel step")
            for i, step in enumerate(section["steps"], 1):
                where = f"{label} step {i}"
                kind, quest = step.get("type"), step.get("quest")
                if kind not in STEP_TYPES or set(step) - STEP_FIELDS:
                    fail(where, f"unknown action or fields ({kind}, {sorted(set(step) - STEP_FIELDS)})")
                    continue
                if not step.get("text") or not ascii_text(step["text"]):
                    fail(where, "step text must be non-empty printable ASCII")
                if "phase" in step and (category != "dungeon" or step["phase"] not in ("prepare", "inside", "after")):
                    fail(where, "phase must be prepare, inside or after on a dungeon step")
                if "uncertain" in step and not ascii_text(step["uncertain"]):
                    fail(where, "live verification note must be printable ASCII")
                if "guide" in step and (not isinstance(step["guide"], str) or step["guide"] not in known_sections):
                    fail(where, "guide must be an existing guide ID")
                if "suggest" in step:
                    check_suggestions(step["suggest"], label, where)
                if "drop" in step and (kind != "note" or not isinstance(step["drop"], list) or not step["drop"] or any(
                        type(id_) is not int or id_ not in ids for id_ in step["drop"])):
                    fail(where, "drop must be a note step's list of quest IDs to abandon")
                if "also" in step:
                    also = step["also"]
                    if not isinstance(also, list) or not also or any(
                        type(id_) is not int or id_ not in route_quests or id_ == quest for id_ in also
                    ) or len(set(also)) != len(also):
                        fail(where, "also must list distinct other route quest IDs")
                if not section.get("side") and len(step.get("text") or "") > 200:
                    fail(where, f"{len(step['text'])} characters of text: a leveling step is read on the move, keep it to 200")
                follow = step.get("breadcrumb")
                if follow is not None and follow not in route_quests:
                    fail(where, f"breadcrumb follow-up {follow} isn't a quest in the route")
                item = step.get("item")
                if item is not None and not (type(item) is int and item > 0 or ascii_text(item)):
                    fail(where, "item must be an item ID or an ASCII item name")
                use = step.get("useItem")
                if isinstance(use, list) and not (use and all(type(i) is int and i > 0 for i in use)):
                    fail(where, "a useItem list must hold item IDs")
                if "startItem" in step and (not quest or type(step["startItem"]) is not int or step["startItem"] <= 0):
                    fail(where, "startItem must be a positive item ID on a quest step")
                if kind in ("sethearth", "hearth") and not step.get("bind"):
                    warn(where, f"{kind} step has no bind town (GetBindLocation name)")
                # An elite quest: the leveling route asks at the pickup whether to take it (the elite's name).
                if "elite" in step and (not quest or not ascii_text(step["elite"]) or not step["elite"].strip()):
                    fail(where, "elite must be the elite's name (printable ASCII) on a quest step")
                for key in ("name", "npc", "flight", "dungeon", "bind"):
                    if key in step and not ascii_text(step[key]):
                        fail(where, f"{key} must be printable ASCII")
                if step.get("optional") and "dungeon" in step and step["dungeon"] not in dungeon_ids:
                    fail(where, f"dungeon pickup names {step['dungeon']}, not a dungeon guide ID")
                for key in ("level", "min"):
                    if key in step and (type(step[key]) is not int or not 1 <= step[key] <= 60):
                        fail(where, f"{key} must be an integer from 1 to 60")
                for key in ("optional", "forever", "logOnly"):
                    if key in step and type(step[key]) is not bool:
                        fail(where, f"{key} must be a boolean")
                # A logOnly step is a class objective the route passes: it must be one class's quest work,
                # or it would show for every class that happens to have the quest.
                if step.get("logOnly") and not (step["type"] in {"complete", "turnin", "goto"} and step.get("quest")
                                                and step.get("class")):
                    fail(where, "a logOnly step must be a class quest's objective, hand-in or stop (complete, turnin or goto; quest; class)")
                for key in ("class", "race"):
                    value = step.get(key)
                    if value is not None and not (ascii_text(value) or isinstance(value, list) and all(map(ascii_text, value))):
                        fail(where, f"{key} must be a token or a list of tokens")
                if "objectives" in step and not (isinstance(step["objectives"], list)
                                                  and all(map(ascii_text, step["objectives"]))):
                    fail(where, "objectives must be a list of ASCII labels")
                if "objectiveIndex" in step:
                    index = step["objectiveIndex"]
                    if kind != "complete" or type(index) is not int or index < 1:
                        fail(where, "objectiveIndex must be a positive quest log objective index on a complete step")
                if kind == "rep" and not (type(step.get("faction")) is int and ascii_text(step.get("factionName"))
                                          and type(step.get("standing")) is int and 1 <= step["standing"] <= 8):
                    fail(where, "a rep step needs faction (ID), factionName and standing (1-8)")
                if "untilStanding" in step and not (type(step.get("faction")) is int
                                                    and type(step["untilStanding"]) is int and 1 <= step["untilStanding"] <= 8):
                    fail(where, "untilStanding needs the step's faction and a standing 1-8")
                if "per" in step and not (kind == "rep" and isinstance(step["per"], list) and len(step["per"]) == 2
                                          and all(type(n) is int and n > 0 for n in step["per"]) and ascii_text(step.get("itemName"))):
                    fail(where, "per = { count, reputation } belongs on a rep step with itemName")
                if kind == "abandon" and not quest:
                    fail(where, "an abandon step needs its quest")
                if kind in ("collect", "buy") and "count" in step and (type(step["count"]) is not int or step["count"] < 1):
                    fail(where, "count must be a positive integer")
                items = step.get("items")
                if items is not None and (kind not in ("collect", "buy") or not isinstance(items, list) or not items or any(
                        not isinstance(pair, list) or len(pair) != 2 or type(pair[0]) is not int or pair[0] < 1
                        or type(pair[1]) is not int or pair[1] < 1 for pair in items)):
                    fail(where, "items must be a list of { itemID, count } pairs on a collect or buy step")
                if kind == "collect" and not item and not items:
                    fail(where, "a collect step needs its item")
                for key in ("maxLevel", "skill"):
                    if key in step and (type(step[key]) is not int or not 1 <= step[key] <= 300):
                        fail(where, f"{key} must be a positive integer")
                if "profession" in step and not ascii_text(step["profession"]):
                    fail(where, "profession must be a profession key such as MINING")
                if "ifItems" in step and (step["type"] != "accept" or not isinstance(step["ifItems"], list) or not step["ifItems"]
                        or not all(isinstance(p, list) and 1 <= len(p) <= 2 and all(type(v) is int and v > 0 for v in p)
                                   for p in step["ifItems"])):
                    fail(where, "ifItems must be a list of { itemID, count } pairs on an accept step")
                if "needRep" in step:
                    lock = step["needRep"]
                    if kind not in ("accept", "turnin") or not isinstance(lock, dict) or type(lock.get("faction")) is not int \
                            or lock.get("standing") not in range(4, 9) or not ascii_text(lock.get("name")) or not ascii_text(lock.get("how")):
                        fail(where, "needRep needs faction, name, how and standing (4-8) on an accept or turn-in step")
                if "ifReady" in step and (step["type"] != "turnin" or step["ifReady"] is not True):
                    fail(where, "ifReady must be true on a turn-in step")
                for key in ("ifOnQuest", "ifDone", "unlessDone", "keepFor"):
                    if key in step and (type(step[key]) is not int or step[key] not in ids):
                        fail(where, f"{key} must be a known quest ID")
                if kind in ("collect", "buy") and (item or items) and "needs" not in step:
                    fail(where, "a collect or buy step needs its item lines (QuestClassData.lua ITEMS)")
                if "needs" in step and (kind not in ("accept", "turnin", "collect", "buy") or not isinstance(step["needs"], list) or not step["needs"]
                        or not all(isinstance(n, list) and len(n) == 3 and type(n[0]) is int and n[0] > 0 and type(n[1]) is int
                                   and n[1] > 0 and ascii_text(n[2]) for n in step["needs"])):
                    fail(where, "needs must be a list of { itemID, count, name } (a name missing? QuestClassData.lua ITEMS)")
                skip_on = step.get("skipOn")
                if skip_on is not None and not all(str(m) in maps for m in (skip_on if isinstance(skip_on, list) else [skip_on])):
                    fail(where, "skipOn must be a known map ID or a list of them")
                for key in ("sticky", "nearest"):
                    if key in step and type(step[key]) is not bool:
                        fail(where, f"{key} must be a boolean")
                if "recoverNearby" in step and (type(step["recoverNearby"]) is not bool or kind != "accept"
                                               or step.get("x") is None or section.get("side")):
                    fail(where, "recoverNearby needs a leveling quest pickup with coordinates")
                path = step.get("path")
                if path is not None and not (step.get("map") and isinstance(path, list) and path and all(
                        isinstance(p, list) and len(p) in (2, 3) and coord(p[0]) and coord(p[1])
                        and (len(p) == 2 or str(p[2]) in maps) for p in path)):
                    fail(where, "path must be {x, y} (or {x, y, map}) points leading to the step's own spot")
                if "points" in step and not (step.get("map") and isinstance(step["points"], list) and len(step["points"]) >= 2
                                             and all(isinstance(p, list) and len(p) == 2 and coord(p[0]) and coord(p[1])
                                                     for p in step["points"])):
                    fail(where, "points must be two or more {x, y} pairs on the step's map")
                chain = step.get("chain", [])
                if not isinstance(chain, list) or any(type(q) is not int or q not in ids for q in chain):
                    fail(where, "chain has an unknown prerequisite")
                    continue
                # Repeatable quests have no QuestV2 row (the game keeps no bit for them).
                if (quest is not None or kind in QUEST_TYPES) and (type(quest) is not int
                                                                   or quest not in ids and not step.get("repeatable")):
                    fail(where, f"unknown quest ID {quest}")
                    continue
                if kind in {"fly", "getfp"} and step.get("flight") not in flights:
                    fail(where, f"unknown flight path {step.get('flight')!r}")
                # A Fly step sits at the destination's flight master (Q.flightStep keeps it current
                # until you land there), and a getfp step at the flight master it teaches.
                candidates = nodes.get(step.get("flight")) if kind in {"fly", "getfp"} else None
                ours = [n for n in candidates or [] if faction[0] in n.get("faction", "AH")]
                node = (ours or candidates or [None])[0]
                if node and step.get("x") is not None:
                    extent = maps.get(str(node["map"]), {})
                    off = None
                    if step.get("map") == node["map"] and extent.get("width"):
                        off = math.hypot((step["x"] - node["x"]) * extent["width"] / 100,
                                         (step["y"] - node["y"]) * extent["height"] / 100)
                    if step.get("map") != node["map"] or (off is not None and off > 60):
                        fail(where, f"{kind} {step.get('flight')!r} must sit at that flight master "
                                    f"(map {node['map']} {node['x']}, {node['y']}), not map {step.get('map')} "
                                    f"{step.get('x')}, {step.get('y')}")
                map_id = step.get("map")
                if map_id is not None and str(map_id) not in maps:
                    fail(where, f"unknown map {map_id}")
                if "x" in step or "y" in step:
                    x, y = step.get("x"), step.get("y")
                    if not (map_id and coord(x) and coord(y)):
                        fail(where, "coordinates require a map and two percentages in 0-100")
                    else:
                        extent = maps.get(str(map_id), {})
                        if previous and previous["map"] == map_id and extent.get("width"):
                            distance = math.hypot((x - previous["x"]) * extent["width"] / 100,
                                                  (y - previous["y"]) * extent["height"] / 100)
                            if distance >= 1250 and kind not in TRAVEL_TYPES and previous["type"] not in TRAVEL_TYPES:
                                warn(where, f"{round(distance)} yd from the prior waypoint with no travel step")
                        previous = step
                elif kind in TRAVEL_TYPES:
                    previous = None
                quest_level = step.get("level")
                if kind == "grind" and type(quest_level) is int:
                    level = max(level, quest_level)
                if kind == "accept" and type(quest_level) is int:
                    if quest_level > level + 5:
                        warn(where, f"{step.get('name')} is more than 5 levels above the section's current target")
                    if quest_level <= level - (5 + level // 10):
                        warn(where, f"{step.get('name')} is grey for level {level}")
                rows.append((section, step, where))
                path = alternates.setdefault(label, []) if section.get("alternate") or category else main_rows
                path.append((section, step, where))

        # Run the actual filtered route for each player shape. Dungeon steps may
        # appear on top of the main route, so also check the combined log.
        # Check shared sections on a character who has no published racial start.
        races = {""} | set(route["starts"])
        classes = {None}
        for section, step, _ in rows:
            if isinstance(section.get("class"), str):
                classes.add(section["class"])
            for key, values in (("race", races), ("class", classes)):
                rule = step.get(key)
                if isinstance(rule, list):
                    values.update(v for v in rule if isinstance(v, str))
                elif isinstance(rule, str):
                    values.add(rule)
        # A dungeon pickup on the route is handed in inside its dungeon guide; once the route is past
        # that dungeon's run window (its last level + 3, as Q.readyRun uses) it no longer holds a slot.
        # Elite quests on the leveling route (asked at the pickup) and the quests that need them: a skip
        # passes them together, so the plain pass leaves them out and the optional/dungeon pass takes them.
        elite = {s.get("quest") for sec, s, _ in rows if s.get("elite") and not sec.get("side")}
        grown = True
        while grown:
            grown = False
            for sec, s, _ in rows:
                if (not sec.get("side") and s.get("quest") and s["quest"] not in elite
                        and any(c in elite for c in s.get("chain") or [])):
                    elite.add(s["quest"])
                    grown = True
        dungeon_end = {s["id"]: s["levels"][1] + 3 for s in sections if s.get("category") == "dungeon"}
        dungeon_pick = {s.get("quest"): dungeon_end.get(s.get("dungeon")) for _, s, _ in rows
                        if s["type"] == "accept" and s.get("dungeon") in dungeon_end}
        # A class quest the route picks up and a class guide hands in (the Skyborne druid's Moonglade call,
        # done with Teleport: Moonglade): past that guide's last level + 3 it no longer holds a slot either.
        for s in sections:
            if s.get("side") and s.get("class") and not s.get("category"):
                for st in s["steps"]:
                    if st.get("type") == "turnin" and st.get("quest") and st["quest"] not in dungeon_pick:
                        dungeon_pick[st["quest"]] = s["levels"][1] + 3
        for race in sorted(races or {""}):
            for class_ in sorted(classes, key=lambda token: token or ""):
                for path, dungeons in product([main_rows, *alternates.values()], (False, True)):
                    active, finished, retired, gated_out = set(), set(), set(), set()
                    # An optional turn-in for a quest picked up in another guide (a carried breadcrumb), and
                    # a logOnly step (work on a quest from another guide): the guide shows them only while
                    # the quest is in your log, so they need no accept here.
                    picked = {s.get("quest") for sec, s, _ in path if s["type"] == "accept"
                              and matches(sec.get("start"), race) and matches(s.get("race"), race)
                              and matches(sec.get("class"), class_) and matches(s.get("class"), class_)}
                    for section, step, where in path:
                        # Elite quests (asked at the pickup) count as taken in the optional/dungeon pass.
                        if not (matches(section.get("start"), race) and matches(step.get("race"), race)
                                and matches(section.get("class"), class_) and matches(step.get("class"), class_)) or (
                                (step.get("optional") or step.get("quest") in elite and not section.get("side"))
                                and not dungeons and section.get("category") != "dungeon") or (
                                step.get("optional") and step["type"] in {"complete", "turnin"}
                                and step.get("quest") not in picked) or step.get("logOnly"):
                            continue
                        # A leveling handoff can depend on a quest from a separate route. The
                        # dungeon checklist checks its external prerequisites separately.
                        if not section.get("category") and step.get("ifDone") and step["ifDone"] not in finished:
                            if step["type"] == "accept" and step.get("quest"):
                                gated_out.add(step["quest"])
                            continue
                        kind, quest = step["type"], step.get("quest")
                        # The game waits with the other steps of a pickup its gate left out (Quests.lua).
                        if kind in {"complete", "turnin"} and quest in gated_out and quest not in active:
                            continue
                        if kind == "accept" and any(r in gated_out and r not in finished for r in step.get("chain", [])):
                            gated_out.add(quest)
                            continue
                        # A clean-up note: quests the player abandons here if they still hold them.
                        active.difference_update(step.get("drop", []))
                        if not section.get("category"):
                            gone = {q for q in active if dungeon_pick.get(q) is not None
                                    and section["levels"][0] > dungeon_pick[q]}
                            active.difference_update(gone)
                            retired.update(gone)
                        if kind == "accept":
                            for required in step.get("chain", []):
                                if required not in finished:
                                    fail(where, f"quest {quest} accepted before prerequisite {required} was turned in")
                            if quest in active or quest in finished:
                                fail(where, f"quest {quest} accepted twice")
                            active.add(quest)
                            if len(active) > cap:
                                fail(where, f"quest log has {len(active)} quests (cap {cap})")
                        elif kind in {"complete", "turnin"}:
                            if quest not in active and quest not in retired:
                                fail(where, f"{kind} for quest {quest} before its accept")
                            if kind == "turnin":
                                active.discard(quest)
                                finished.add(quest)
    return list(dict.fromkeys(messages))


def recorder_rows(file):
    from lupa.lua51 import LuaRuntime

    if file.stat().st_size > 8 * 1024 * 1024:
        raise ValueError(f"{file} exceeds the SavedVariables size limit")
    lua = LuaRuntime(register_eval=False, register_builtins=False, max_memory=64 * 1024 * 1024)
    reader = lua.eval("""function(source)
        local env = {}
        local chunk = assert(loadstring(source))
        setfenv(chunk, env)
        debug.sethook(function() error("saved variables exceeded instruction limit") end, "", 10000000)
        local ok, err = pcall(chunk)
        debug.sethook()
        assert(ok, err)
        return env.LevelingCodexDB and env.LevelingCodexDB.rec
    end""")
    rows = reader(file.read_text(encoding="utf-8-sig"))
    if rows:
        for i in range(1, len(rows) + 1):
            yield dict(rows[i].items())


def draft_steps(rows):
    detail = {}
    for row in rows:
        kind, quest = row.get("type"), row.get("quest")
        if kind == "detail":
            if quest:
                detail[quest] = row
            continue
        if kind not in STEP_TYPES:
            continue
        if kind == "accept" and quest in detail:
            offer = detail.pop(quest)
            row = {**row, **{k: v for k, v in offer.items() if k != "type" and v}}
        draft = {k: v for k, v in row.items() if k in STEP_FIELDS and v != ""}
        if kind in {"fly", "getfp"} and row.get("name"):
            draft["flight"] = row["name"]
        for key in ("x", "y"):
            if key in draft:
                draft[key] = round(draft[key], 2)
        draft["text"] = draft.get("text") or "Review this observation and write the route instruction."
        yield draft


def main():
    from gamedata import load_lua_global, load_reference

    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    audit_parser = commands.add_parser("audit")
    audit_parser.add_argument("--cap", type=int, default=20)
    importer = commands.add_parser("import")
    importer.add_argument("files", nargs="*", type=Path)
    args = parser.parse_args()
    if args.command == "audit":
        if args.cap < 1:
            parser.error("--cap must be positive")
        data = load_lua_global(ROUTES, "LevelingCodexQuests")
        results = audit(data, load_reference(), args.cap)
        for _, severity, message in results:
            print(f"{severity}: {message}")
        if any(severity == "error" for _, severity, _ in results):
            return 1
        print(f"Route audit passed ({sum(len(s['steps']) for route in data.values() for s in route['sections'])} steps).")
    else:
        wow = Path(os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")) / "World of Warcraft"
        files = args.files or sorted(wow.glob("_forever_/WTF/Account/*/SavedVariables/LevelingCodex.lua"))
        if not files:
            parser.error("no recorder files found; pass the path to LevelingCodex.lua")
        drafts = [step for file in files for step in draft_steps(recorder_rows(file))]
        print(json.dumps(drafts, indent=2, ensure_ascii=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
