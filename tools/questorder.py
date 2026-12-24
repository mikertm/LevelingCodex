"""Shorter orders for the quest routes: which steps would save walking somewhere else in their chapter.

    python tools/questorder.py HORDE ORC,TAUREN [--section ID,...] [--save 150] [--all]

Every chapter is cut at its flights, boats and hearths. Inside each piece the tool moves runs of
steps (and turns stretches round) while that shortens the straight-line walk and keeps the rules:
a pickup before its goals, the goals before the hand-in, a hand-in before the quests it opens
(`chain`), and steps that aren't quests (buy, collect, goto, train) with the step they lead to.
The piece keeps its first and last step. Each line is one move, the biggest first; the moves build
on each other, so read them from the top.

It knows no walls, caves, levels or log limit: a suggestion is a place to look, not a fix.
`--all` adds side guides (class, dungeon, special) to the leveling chapters.
"""
import argparse
import math

from gamedata import load_lua_global, load_reference
from questroute import ROUTES, matches

TRAVEL = {"fly", "boat", "hearth"}
QUEST = {"accept", "complete", "turnin"}


def worlds():
    """uiMap -> continent, north, west, height, width in world yards."""
    out = {}
    for key, row in load_reference()["quests"]["maps"].items():
        world, size = row.get("world"), row.get("size") or [row.get("width"), row.get("height")]
        if world and size[0]:
            out[int(key)] = (world[0], world[1], world[2], size[1], size[0])
    return out


def pieces(section, race, class_, spot):
    rows, piece = [], []
    for index, step in enumerate(section["steps"], 1):
        if not (matches(step.get("race"), race) and matches(step.get("class"), class_)):
            continue
        if step.get("optional") or step.get("startItem") or step.get("logOnly") or step.get("sticky"):
            continue
        where = spot(step)
        if step["type"] in TRAVEL:
            rows.append(piece)
            piece = []
            if where:
                piece.append((index, step, where))
        elif where:
            piece.append((index, step, where))
    rows.append(piece)
    return [p for p in rows if len(p) > 3]


def groups(piece):
    """Units that move together: a step that isn't a quest's rides with the next quest step."""
    units, held = [], []
    for row in piece:
        held.append(row)
        if row[1]["type"] in QUEST:
            units.append(held)
            held = []
    if held:
        units.append(held)
    return units


def before(a, b):
    """True when unit a has to stay ahead of unit b."""
    for _, s, _ in a:
        for _, t, _ in b:
            if s["type"] not in QUEST or t["type"] not in QUEST:
                continue
            if s["quest"] == t["quest"]:
                if not (s["type"] == t["type"] == "complete"):
                    return True
            elif s["type"] == "turnin" and t["type"] == "accept" and s["quest"] in (t.get("chain") or []):
                return True
    return False


def improve(piece, save, dist):
    units = groups(piece)
    n = len(units)
    late = [[before(units[a], units[b]) for b in range(n)] for a in range(n)]
    order, moves = list(range(n)), []
    first = [u[0][2] for u in units]
    last = [u[-1][2] for u in units]
    link = [[dist(last[a], first[b]) for b in range(n)] for a in range(n)]
    flat = [dist(first[a], last[a]) == 0 for a in range(n)]

    def total(o):
        return sum(link[a][b] for a, b in zip(o, o[1:]))

    while True:
        best = None
        base = total(order)
        for i in range(1, n - 1):
            for j in range(i, min(n - 1, i + 25)):
                block = order[i:j + 1]
                gain = link[order[i - 1]][block[0]] + link[block[-1]][order[j + 1]] - link[order[i - 1]][order[j + 1]]
                if gain >= save:
                    for step, stop in ((-1, 0), (1, n - 1)):
                        k = i - 1 if step < 0 else j + 1
                        while k != stop:
                            other = order[k]
                            if any(late[other][b] if step < 0 else late[b][other] for b in block):
                                break
                            left, right = (order[k - 1], other) if step < 0 else (other, order[k + 1])
                            saved = gain - link[left][block[0]] - link[block[-1]][right] + link[left][right]
                            if saved >= save and (not best or saved > best[0]):
                                best = (saved, i, j, k, step)
                            k += step
                if j > i and all(flat[b] for b in block):
                    saved = (link[order[i - 1]][block[0]] + link[block[-1]][order[j + 1]]
                             - link[order[i - 1]][block[-1]] - link[block[0]][order[j + 1]])
                    if saved >= save and (not best or saved > best[0]) and not any(
                            late[a][b] for x, a in enumerate(block) for b in block[x + 1:]):
                        best = (saved, i, j, None, 0)
        if not best:
            return moves, base
        saved, i, j, k, step = best
        block = order[i:j + 1]
        if step == 0:
            order[i:j + 1] = block[::-1]
            moves.append((saved, "turn round", block, None))
        else:
            rest = order[:i] + order[j + 1:]
            at = k if step < 0 else k - len(block) + 1
            moves.append((saved, "move before" if step < 0 else "move after", block, order[k]))
            order = rest[:at] + block + rest[at:]
        if len(moves) > 40:
            return moves, base


def words(unit):
    index, step, _ = unit[-1]
    return f"#{index} {step['type']} {step.get('quest') or ''} {step.get('npc') or step.get('name') or ''}".strip()


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("faction", choices=("ALLIANCE", "HORDE"))
    parser.add_argument("races")
    parser.add_argument("classes", nargs="?", default="WARRIOR")
    parser.add_argument("--section")
    parser.add_argument("--save", type=float, default=150)
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    maps = worlds()

    def spot(step):
        if step.get("x") is None or step.get("map") not in maps:
            return None
        continent, north, west, height, width = maps[step["map"]]
        return continent, north - step["y"] / 100 * height, west - step["x"] / 100 * width

    def dist(a, b):
        return 5000 if a[0] != b[0] else math.hypot(a[1] - b[1], a[2] - b[2])

    seen = set()
    for section in load_lua_global(ROUTES, "LevelingCodexQuests")[args.faction]["sections"]:
        if args.section and section["id"] not in args.section.split(","):
            continue
        if section.get("side") and not args.all and not args.section:
            continue
        for race in args.races.split(","):
            if not matches(section.get("start"), race) or not matches(section.get("race"), race):
                continue
            for class_ in args.classes.split(","):
                lines = []
                for piece in pieces(section, race, class_, spot):
                    moves, base = improve(piece, args.save, dist)
                    units = groups(piece)
                    for saved, what, block, other in moves:
                        run = words(units[block[0]]) + (f" .. {words(units[block[-1]])} ({len(block)})" if len(block) > 1 else "")
                        lines.append(f"   {saved:5.0f} yd: {what} {words(units[other]) + ':' if other is not None else ''} {run}")
                fresh = [line for line in lines if (section["id"], line) not in seen]
                seen.update((section["id"], line) for line in lines)
                if fresh:
                    print(f"{section['id']} {race} {class_}")
                    print("\n".join(fresh))


if __name__ == "__main__":
    main()
