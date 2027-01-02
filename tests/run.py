"""Headless test harness for Leveling Codex.

    python tests/run.py            # everything
    python tests/run.py -k WARRIOR # only runs whose name contains WARRIOR
    python tests/run.py -v         # also print data-lint warnings in full

Needs: pip install lupa   (uses lupa's bundled Lua 5.1, the WoW dialect)

Loads the files listed in LevelingCodex.toc into a mocked WoW: Forever client (tests/wowmock.lua)
for all 9 classes plus an unsupported one, with the full API and with optional APIs removed,
and runs tests/scenarios.lua. Fails on any Lua error, failed assertion, non-ASCII runtime text,
or macro over the client's limits.
"""
import glob
import multiprocessing
import os
import re
import sys
import time
import zlib

try:
    import lupa.lua51 as lupa
except ImportError:
    sys.exit("lupa is missing: pip install lupa")

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
# Abilities you have without a trainer (weapon attacks): never flagged by the castsequence lint.
INNATE = {"Attack", "Shoot", "Auto Shot", "Throw"}
CLASSES = ["WARRIOR", "MAGE", "HUNTER", "ROGUE", "PRIEST", "PALADIN", "SHAMAN", "WARLOCK", "DRUID"]
UNSUPPORTED = "DEATHKNIGHT"

# Scenario sequences. Each runs in a fresh Lua state.
MAIN = ["makeTalentWindow:name", "talentBeforeLogin", "login", "talentBeforeLoginCheck", "levelups",
        "bannerMouse", "bannerTest", "browse", "everyButton", "settings", "minimap", "compartment", "slash", "macros",
        "macroAutoUpdate", "combatLevelUp", "ownMacroSameName", "talentByName", "talentGuideOff", "talentFinderCost",
        "talentPooledButtons", "talentCloseDirect", "talentPoints", "talentShape", "copyMacro", "scrollMemory",
        "gamepadClose", "binding", "debugReport", "artUsed", "pagePolish", "sharedPieces", "pageSpare", "talentTree", "talentTreeLayout", "talentPathPick", "pathMacros", "oldMacroBodies", "sequenceAfterTraining", "smartMacros", "macroBars", "macroBarsPath", "smartMacrosForever", "macroMockups",
        "tabGlow", "keycapsLight", "bannerBuiltIn", "talentHintOnScreen", "talentTraceThemed", "controllerSides", "bannerFindsDisplay", "noFalseLostNote"]
ICON = ["makeTalentWindow:icon:ClassTalentFrame", "login", "talentByIcon", "talentFinderCost", "talentCloseDirect",
        "talentPoints", "talentShape", "lateTalentUI"]
# The client has every API but none of the Blizzard art files: everything falls back.
NOART = ["skills:BS;97;150,MI;140;225:professions", "makeTalentWindow:name", "login", "profTab", "levelups", "browse", "everyButton", "settings", "talentByName",
         "talentPoints", "talentShape", "copyMacro", "debugReport", "artUsed", "pagePolish", "sharedPieces", "pageSpare", "talentTree", "macroMockups"]
PERSISTED = ["persist", "login", "browse", "settings", "bannerTest", "minimap", "talentPathSaved", "euiDebug"]
# external UI installed ("eui" makes it before the addon loads; "eui:off" = its skin turned off for the
# Codex, "eui:manual" = its callback runs only at the euiDispatch step).
EUI = ["eui", "makeTalentWindow:name", "login", "questStart", "euiSkin", "talentByName", "classTrainer", "euiCards",
       "browse", "everyButton", "euiThemePick", "euiAccent", "copyMacro", "debugReport", "euiDebug"]
EUI_OTHER_CLASS = [s for s in EUI if s != "classTrainer"]  # the trainer scenario lists Warrior spells
EUI_CARDS = [["eui", "vendorShopping", "euiCards"], ["eui", "makeCraftWindow", "login", "craftTrace", "euiCards"]]
EUI_OFF = ["eui:off", "login", "euiOff"]
EUI_LATE = ["eui:manual", "login", "euiLate"]
EUI_EARLY = ["eui:manual", "euiDispatch", "login", "euiSkinOn"]
EUI_PERSISTED = ["persist", "eui", "login", "euiSkinOn"]
LOST = ["lost", "login", "lostSavedVariables"]
# The class runs also spend talents before login: the path they follow is picked.
LOST_TALENTS = ["lost", "talentSeed", "login", "lostSavedVariables", "talentPathLost"]
# Gathering tracking (Find Herbs / Find Minerals) that the client drops at login and loading screens.
TRACK = ["trackKnown:herbs,minerals", "login", "trackRestored", "trackLoadingScreen", "trackDeath", "trackCombat",
         "trackOtherChoice", "trackSettingOff", "trackDebug"]
TRACK_MULTI = ["trackKnown:herbs,minerals,multi", "login", "trackRestored", "trackLoadingScreen"]
TRACK_KICK = ["trackKnown:herbsOn", "login", "trackKick", "trackLoadingScreen"]
TRACK_LEARN = ["trackKnown", "login", "trackLearn"]
# Professions: skills read through GetProfessions or only the classic skill list, or none at all.
PROF = ["skills:BS;97;150,MI;140;225:professions", "login", "profDebug", "profTab", "profTabCases", "profTabAfterTheme", "trainerReqs"]
PROF_LINES = ["skills:BS;97;150,MI;140;225:skilllines", "login", "profDebug", "profCollapsed"]
PROF_CLOSED = ["skills:BS;97;150,MI;140;225:skilllines", "skillsClosed", "login", "profCollapsedCold"]
PROF_NONE = ["login", "profNone"]
PROF_UPS = ["login", "profSkillUps", "profLevelTier", "tailorSkillUps", "enchantSkillUps"]
# Enchanting: rods, Motes as Strange Dust, the disenchanting section and the bag scan.
ENCHANT = ["skills:EN;150;225:professions", "login", "enchantDebug", "enchantTab", "enchantTabCases", "enchantBags"]
ENCHANT_LINES = ["skills:EN;150;225:skilllines", "login", "enchantDebug"]
# Tailoring: the shopping list in cloth, the cloth section, the classic skill list.
TAILOR = ["skills:TA;150;225:professions", "login", "tailorDebug", "tailorTab", "tailorTabCases"]
TAILOR_ONLY = ["skills:TA;20;75:professions", "login", "tailorOnly"]
TAILOR_LINES = ["skills:TA;150;225:skilllines", "login", "tailorDebug"]
TAILOR_CLOSED = ["skills:TA;150;225:skilllines", "skillsClosed", "login", "tailorClosed"]
PROF_BANNER = ["login", "bannerOpensTarget"]
HERBALISM = ["skills:HE;1;75:professions:Alliance:Human", "login"]
# The controller uses Codex navigation and leaves the protected UI alone.
PAD = ["login", "escapeClose", "gamepadClose", "padProtectedActions", "padThemeRebuild", "padTabs", "padCombatOpen", "padPickUp",
       "padNavigation", "padMouseUser", "padBackupScroll", "padBackupCombat", "padCopyBox", "padTalents", "padStickKeepsFocus", "padTalentPaths", "padHighlightClips", "padStepWindow", "padCycle"]
# The crafting window: classic trade skill calls, or retail's C_TradeSkillUI.
CRAFT = ["makeCraftWindow", "login", "craftTrace", "craftEventFirst", "craftNotLearned", "craftFiltered", "craftClassicStubs", "craftGrey",
         "craftScrolled", "craftHandsOff", "craftRowBackoff", "craftOnHide", "craftHintClearsBar", "craftGuideOff", "craftSmelting", "craftSmeltingCases", "craftTailoring", "craftEnchanting", "debugReport"]
CRAFT_RETAIL = ["makeCraftWindow:retail", "login", "craftTrace", "craftScrolled", "craftHandsOff", "craftTailoring", "craftEnchanting"]
# Forever's own crafting window: a ScrollBox list (anonymous pooled rows, no FauxScrollFrame).
CRAFT_SCROLLBOX = ["makeCraftWindow:scrollbox", "login", "craftScrolled", "craftHandsOff"]

PERSISTED_DB = """
LevelingCodexDB = { theme = "codex", pad = "ps", toastPos = { "TOP", "TOP", 10, -100 }, toastScale = 1.3,
  windowPos = { "CENTER", "CENTER", 50, 0 }, windowScale = 0.9, minimapAngle = 45, quiet = true, noAutoMacros = true }
LevelingCodexCharDB = { made = { Fight = true }, talentPath = "fury" }
"""

# Saved variables didn't load, but last session's macros (made at level 25) are still there.
LOST_DB = """
MOCK.level = 25
MOCK.macros[1] = { name = "MyOwn", icon = 1, body = "/say mine", perChar = true }
for _, m in ipairs(LevelingCodexData[MOCK.class].macros) do
  if 25 >= m.lo and 25 <= m.hi then
    MOCK.macros[#MOCK.macros + 1] = { name = m.name, icon = 134400, body = m.body, perChar = true }
  end
end
"""


def toc_files():
    """Files the client would load, and problems with the .toc files."""
    problems = []
    a = open(os.path.join(ROOT, "LevelingCodex.toc"), "rb").read()
    b = open(os.path.join(ROOT, "LevelingCodex_Camelot.toc"), "rb").read()
    if a != b:
        problems.append("toc: LevelingCodex.toc and LevelingCodex_Camelot.toc differ")
    text = a.decode("utf-8")
    if "## Version: @project-version@" not in text:
        problems.append("toc: '## Version: @project-version@' missing")
    if "## Interface: 16001" not in text:
        problems.append("toc: '## Interface: 16001' missing")
    files = []
    for line in text.splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            path = os.path.join(ROOT, line.replace("\\", os.sep))
            if not os.path.exists(path):
                problems.append("toc: listed file missing: " + line)
            files.append(path)
    return files, problems


def bindings_checks():
    """Bindings.xml: a header is declared once, on its first binding (the bindings after it fall
    under it); a second declaration logs "Binding header X was attempted to be loaded more than
    once" at every load. Binding names are unique."""
    import xml.etree.ElementTree as ET
    problems = []
    root = ET.parse(os.path.join(ROOT, "Bindings.xml")).getroot()
    headers, names = set(), set()
    for b in root.iter("Binding"):
        header, name = b.get("header"), b.get("name")
        if header:
            if header in headers:
                problems.append("Bindings.xml: header %s declared again on %s (declare it on the first binding only)"
                                % (header, name))
            headers.add(header)
        if name in names:
            problems.append("Bindings.xml: binding %s listed twice" % name)
        names.add(name)
    return problems


def binding_bodies():
    """The Lua each key binding in Bindings.xml runs (the client loads the file by itself)."""
    import xml.etree.ElementTree as ET
    path = os.path.join(ROOT, "Bindings.xml")
    if not os.path.exists(path):
        return []
    root = ET.parse(path).getroot()
    # CLICK bindings have no body: the client clicks the named button.
    return [(b.text or "").strip() for b in root.iter("Binding") if (b.text or "").strip()]


def lua_path(p):
    return p.replace("\\", "/")


def art_files():
    """Every Blizzard art path Art.lua uses (for the no-art run)."""
    src = open(os.path.join(ROOT, "Art.lua"), encoding="utf-8").read()
    block = src[src.index("A.FILES = {"):]
    block = block[:block.index("\n}")]
    return [p.replace("\\\\", "\\") for p in re.findall(r'"(Interface[^"]+)"', block)]


def new_state(cls, minimal, files, pre=None, noart=False, walk=()):
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding=None)
    lua.globals()[b"PYTHON_INFLATE"] = lambda s, method=None: zlib.decompress(s)
    lua.execute(b'dofile("' + lua_path(os.path.join(HERE, "wowmock.lua")).encode() + b'")')
    setup = lua.eval(b"function(c, m, noart) MOCK.setup({ class = c, minimal = m, noArt = noart }); MOCK.noArt = noart end")
    setup(cls.encode(), minimal, lua.table_from([p.encode() for p in art_files()]) if noart else None)
    lua.execute(b'dofile("' + lua_path(os.path.join(HERE, "scenarios.lua")).encode() + b'")')
    if pre:
        lua.execute(pre.encode())
    bodies = binding_bodies()
    lua.execute(("BINDING_BODIES = {" + ",".join("%r" % b for b in bodies) + "}").encode())
    lua.execute(b"MOCK.snapshotGlobals()")
    for f in files:
        # the walking map (11 MB) only for the runs that walk it (pre-step `walk:<map>`): without it
        # every other run checks the older navigation, which still leads where the map can't
        n = os.path.basename(f)
        if n.startswith("WalkData") and n[8:-4] not in walk:
            continue
        err = lua.eval(b"function(p) return MOCK.try(MOCK.loadFile, p) end")(lua_path(f).encode())
        if err:
            return lua, "load %s: %s" % (os.path.basename(f), err.decode("utf-8", "replace"))
    # the route plan runs whole in one slice, so a scenario sees it right after the event
    # (scenario questSlicedPlan sets its own slice)
    lua.execute(b"if MOCK.ns.quests then MOCK.ns.quests.SLICE_MS = 1e9; MOCK.ns.quests.BAG_DELAY = 0; MOCK.ns.quests.REFRESH_SOON = 0; MOCK.ns.quests.POSITION_CACHE = false end if MOCK.ns.auction then MOCK.ns.auction.WARM_MS = 1e9; MOCK.ns.auction.SWEEP_MS = 1e9 end if MOCK.ns.loot then MOCK.ns.loot.RANK_MS = 1e9 end if MOCK.ns.auctionUpgrades then MOCK.ns.auctionUpgrades.SLICE_MS = 1e9 end MOCK.ns.EDGE_MS = 1e9 if MOCK.ns.walk then MOCK.ns.walk.SLICE_MS = 1e9 end if MOCK.ns.questSupport then MOCK.ns.questSupport.BUILD_MS = 1e9 end if MOCK.ns.auctionMarket then MOCK.ns.auctionMarket.MEMO_MIN = 0 end")
    return lua, None


def is_pre_step(step):
    """Steps that set up the client before the addon loads, not scenarios."""
    return step in ("persist", "lost") or step == "eui" or step.startswith(("eui:", "walk:", "locale:"))


def run_sequence(name, cls, minimal, files, steps):
    pre = PERSISTED_DB if "persist" in steps else ""
    for step in steps:
        if step == "eui" or step.startswith("eui:"):
            opts = ", ".join("%s = true" % o for o in step.split(":")[1:])
            pre += "\nMOCK.makeSkinProvider({ %s })\n" % opts
        elif step.startswith("locale:"):  # a client in another language (tests/localemock.lua)
            pre += '\nMOCK_ROOT = "%s"\ndofile("%s")\nMOCK.setLocale("%s")\n' % (
                lua_path(ROOT), lua_path(os.path.join(HERE, "localemock.lua")), step[7:])
    lua, err = new_state(cls, minimal, files, pre or None, noart=steps is NOART,
                         walk=[s[5:] for s in steps if s.startswith("walk:")])
    if not err and "lost" in steps:
        lua.execute(LOST_DB.encode())
    failures = []
    if err:
        return [err], []
    try_ = lua.eval(b"function(name, ...) return MOCK.try(SCENARIOS[name], ...) end")
    for step in steps:
        if is_pre_step(step):
            continue
        parts = step.split(":")
        args = [p.encode() for p in parts[1:]]
        err = try_(parts[0].encode(), *args)
        if err:
            failures.append("%s: %s" % (parts[0], err.decode("utf-8", "replace")))
    lua.execute(b"MOCK.checkGlobals()")
    problems = [p.decode("utf-8", "replace") for p in lua.eval(b"MOCK.problems").values()]
    return failures, problems


# ---------------------------------------------------------------------------
# Static data checks (Data.lua)
# ---------------------------------------------------------------------------

def strip_rank(s):
    return re.sub(r"\s*\(Rank \d+\)\s*$", "", s).strip()


def data_checks():
    """Hard errors and soft warnings about the generated guide data."""
    errors, warnings = [], []
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    lua.execute(open(os.path.join(ROOT, "Data.lua"), encoding="utf-8").read())
    data = lua.globals().LevelingCodexData
    for cls in CLASSES:
        d = data[cls]
        if d is None:
            errors.append("data: no guide for " + cls)
            continue
        for key in ("spec", "guide", "plan", "train", "br", "macros"):
            if d[key] is None:
                errors.append("data %s: missing %s" % (cls, key))
        # talent plan: one point per level 10-60, ranks within max
        seen, ranks = {}, {}
        for p in d.plan.values():
            for lvl in range(p["from"], p["to"] + 1):
                if lvl in seen:
                    errors.append("data %s: two talents at level %d" % (cls, lvl))
                seen[lvl] = p.name
            ranks[p.name] = ranks.get(p.name, 0) + (p["to"] - p["from"] + 1)
            if ranks[p.name] > p.max:
                errors.append("data %s: %s gets %d points, max %d" % (cls, p.name, ranks[p.name], p.max))
            if not p.icon:
                errors.append("data %s: %s has no icon" % (cls, p.name))
        missing = [lvl for lvl in range(10, 61) if lvl not in seen]
        if missing:
            errors.append("data %s: no talent at levels %s" % (cls, missing))
        # when each spell is first available (trainer or talent)
        learned = {}
        for t in d.train.values():
            for s in t.spells.values():
                n = strip_rank(s)
                learned[n] = min(learned.get(n, 99), t.level)
        for p in d.plan.values():
            learned[p.name] = min(learned.get(p.name, 99), p["from"])
        for m in d.macros.values():
            where = "data %s: macro %s (%d-%d)" % (cls, m.name, m.lo, m.hi)
            if len(m.name.encode()) > 16:
                errors.append(where + ": name over 16 characters")
            if len(m.body.encode()) > 255:
                errors.append(where + ": body is %d characters (max 255)" % len(m.body.encode()))
            if any(ord(c) > 127 for c in m.body + m.name):
                errors.append(where + ": non-ASCII in name or body")
            # /castsequence stalls on a step you haven't learned yet
            for line in m.body.split("\n"):
                mt = re.match(r"/castsequence\s+(?:\[[^\]]*\]\s*)*(?:reset=\S+\s+)?(.*)", line)
                if not mt:
                    continue
                for step in mt.group(1).split(","):
                    step = re.sub(r"^\s*!?", "", step).strip()
                    if not step or step in INNATE or step == "null":  # null: the press does nothing
                        continue
                    at = learned.get(step)
                    if at is None:
                        warnings.append(where + ": castsequence step '%s' is not in the trainer list or talent plan" % step)
                    elif at > m.lo:
                        warnings.append(where + ": castsequence step '%s' is only learned at %d, so the sequence stalls at levels %d-%d"
                                        % (step, at, m.lo, at - 1))
    prof_errors, prof_warnings = prof_shape_checks()
    game_errors, game_warnings = game_checks()
    choice_errors, choice_warnings = quest_choice_checks()
    return (errors + prof_errors + game_errors + quest_mob_checks() + quest_npc_checks() + quest_shop_checks() + quest_danger_checks() + quest_service_checks() + farm_spot_checks()
            + quest_flight_checks() + recipe_data_checks() + name_data_checks() + macro_item_checks() + choice_errors + quest_reward_checks() + quest_where_checks() + quest_part_checks() + release_notes_checks() + talent_tree_checks()
            + talent_path_checks() + path_macro_checks() + gold_farm_checks(),
            warnings + prof_warnings + game_warnings + choice_warnings)


def quest_choice_checks():
    """Each faction has a leveling guide for every level 30-60, and the owner asked for at least three
    choices (main route plus alternates) at each of those levels: a gap fails, fewer than three warns."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    import questroute
    data = gamedata.load_lua_global(questroute.ROUTES, "LevelingCodexQuests")
    errors, warnings = [], []
    for faction in ("ALLIANCE", "HORDE"):
        sections = [s for s in data[faction]["sections"] if not s.get("side")]
        for level in range(30, 61):
            count = sum(1 for s in sections if s["levels"][0] <= level <= s["levels"][1])
            if count == 0:
                errors.append("quest route %s: no leveling guide covers level %d" % (faction, level))
            elif count < 3:
                warnings.append("quest route %s: only %d leveling guide(s) cover level %d" % (faction, count, level))
    return errors, warnings


def quest_reward_checks():
    """What a special chain or class guide gives you (`reward`, QuestClassData.lua's REWARDS): one
    ASCII line of at most 60 characters with no closing period, only on special and class guides,
    and every REWARDS id names a real guide."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    import questroute
    data = gamedata.load_lua_global(questroute.ROUTES, "LevelingCodexQuests")
    errors, ids, count = [], set(), 0
    for faction in ("ALLIANCE", "HORDE"):
        for s in data[faction]["sections"]:
            ids.add(s["id"])
            reward = s.get("reward")
            if reward is None:
                continue
            count += 1
            where = "quest reward %s %s" % (faction, s["id"])
            if s.get("category") != "special" and not s.get("class"):
                errors.append(where + ": only special and class guides say what you get")
            if any(ord(c) > 127 for c in reward) or len(reward) > 60 or reward.endswith("."):
                errors.append(where + ": one ASCII line of at most 60 characters, no closing period: " + repr(reward))
    text = open(os.path.join(ROOT, "QuestClassData.lua"), encoding="utf-8").read()
    for rid in re.findall(r'^    \["([a-z0-9-]+)"\] = "', text, re.M):
        if rid not in ids:
            errors.append("quest reward: REWARDS names %s, which is no guide" % rid)
    if count < 100:
        errors.append("quest reward: only %d guides say what you get (expected 100 or more)" % count)
    return errors


def quest_part_checks():
    """A `complete` step without an objective index is only done when the whole quest is ready. When
    a later step of the section still works on that quest, the first one would never finish: give it
    `objectivePart`, `sticky` or a "collect" step, or (when the game shows nothing) say "Use Next"."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    import questroute
    data = gamedata.load_lua_global(questroute.ROUTES, "LevelingCodexQuests")

    def together(a, b):
        for key in ("class", "race"):
            one, two = (set(v if isinstance(v, list) else [v]) if v else None for v in (a.get(key), b.get(key)))
            if one and two and not one & two:
                return False
        return True

    errors = []
    for faction in ("ALLIANCE", "HORDE"):
        for s in data[faction]["sections"]:
            work = [step for step in s["steps"] if step["type"] == "complete"]
            for n, step in enumerate(work):
                if step.get("objectiveIndex") or step.get("sticky") or "Use Next" in (step.get("text") or ""):
                    continue
                if any(later["quest"] == step["quest"] and together(step, later) for later in work[n + 1:]):
                    errors.append("quest parts: %s %s: a step for all of quest %s has another one after it"
                                  % (faction, s["id"], step["quest"]))
    return errors


def quest_where_checks():
    """Every accept, turn-in and train step says where its NPC stands: a text that only names them
    ("Accept from X.") needs a line in QuestWhereData.lua (B.WHERE by map and NPC). The phrases are
    short, ASCII and fit inside a sentence, so no comma or space at either end and no full stop."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    import questroute
    data = gamedata.load_lua_global(questroute.ROUTES, "LevelingCodexQuests")
    errors, seen, told = [], set(), 0
    for faction in ("ALLIANCE", "HORDE"):
        for s in data[faction]["sections"]:
            for step in s["steps"]:
                text, npc = step.get("text") or "", step.get("npc")
                if step["type"] not in ("accept", "turnin", "train") or not npc:
                    continue
                if text in ("Accept from %s." % npc, "Turn in to %s." % npc, "Visit %s to train for level" % npc):
                    key = (step.get("map"), npc)
                    if key not in seen:
                        seen.add(key)
                        errors.append("quest where: %s %s: no word on where %s (map %s) stands: add it to QuestWhereData.lua"
                                      % (faction, s["id"], npc, step.get("map")))
                elif re.match(r"(Accept from|Turn in to|Visit) %s, " % re.escape(npc), text):
                    told += 1
    for n, line in enumerate(open(os.path.join(ROOT, "QuestWhereData.lua"), encoding="utf-8"), 1):
        if any(ord(c) > 127 for c in line):
            errors.append("quest where: QuestWhereData.lua:%d isn't ASCII" % n)
        for phrase in re.findall(r'(?:\] = |, )"([^"]*)"', line):
            if phrase != phrase.strip(" ,.") or len(phrase) > 120:
                errors.append("quest where: QuestWhereData.lua:%d: %r must fit inside a sentence" % (n, phrase))
    if told < 3000:
        errors.append("quest where: only %d steps say where their NPC stands (expected 3,000 or more)" % told)
    return errors


def release_notes_checks():
    """Every CHANGELOG.md version section converts to clean release notes (tools/release_notes.py)."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import release_notes
    errors = ["release notes: " + p for p in release_notes.check()]
    # CurseForge gets the Markdown notes: its author console garbled the HTML ones.
    pkgmeta = open(os.path.join(ROOT, ".pkgmeta"), encoding="utf-8").read()
    workflow = open(os.path.join(ROOT, ".github", "workflows", "release.yml"), encoding="utf-8").read()
    if not re.search(r"manual-changelog:\s*\n\s+filename: RELEASE_NOTES\.md\s*\n\s+markup-type: markdown", pkgmeta):
        errors.append("release notes: .pkgmeta's manual-changelog must be RELEASE_NOTES.md with markup-type: markdown")
    if "tools/release_notes.py \"$GITHUB_REF_NAME\" > RELEASE_NOTES.md" not in workflow:
        errors.append("release notes: release.yml must write RELEASE_NOTES.md with tools/release_notes.py")
    return errors


def recipe_data_checks():
    """RecipeData.lua (tools/recipedata.py): every recipe of the game reference, for the shopping list."""
    path = os.path.join(ROOT, "RecipeData.lua")
    if not os.path.exists(path):
        return ["recipe data: RecipeData.lua missing"]
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import recipedata
    if open(path, encoding="utf-8").read().replace("\r\n", "\n") != recipedata.build():
        return ["recipe data: RecipeData.lua is out of date: run tools/recipedata.py"]
    return []


def name_data_checks():
    """NameData.lua (tools/namedata.py): every recipe, material, talent and macro spell has an ID for other languages."""
    path = os.path.join(ROOT, "NameData.lua")
    if not os.path.exists(path):
        return ["name data: NameData.lua missing"]
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import namedata
    return namedata.check(open(path, encoding="utf-8").read())


# The same scenarios on a client in another language (tests/localemock.lua): issue 8.
LOCALE_RUNS = {
    "frFR": ["WARRIOR/full/main", "WARRIOR/full/prof-skillups", "PALADIN/full/tailor-skilllines", "WARRIOR/full/craft",
             "WARRIOR/full/craft-retail", "WARRIOR/full/craft-first-aid-cap", "WARRIOR/full/vendor-prof-supplies",
             "WARRIOR/full/auction-shopping", "WARRIOR/full/auction-craft-worth", "WARRIOR/full/talent-learn",
             "WARRIOR/full/quests-questTravelFlight", "WARRIOR/full/quests-questFlightPlan", "WARRIOR/full/quests-questBossSteps",
             "WARRIOR/full/quests-questTargetMark", "PRIEST/full/main"],
    "ruRU": ["MAGE/full/main", "WARRIOR/full/craft", "WARRIOR/full/tailor", "WARRIOR/full/enchant", "WARRIOR/full/vendor-prof-supplies",
             "WARRIOR/full/auction-shopping", "WARRIOR/full/quests-questFlightToBoat"],
}


def macro_item_checks():
    """MacroItemData.lua (tools/macroitems.py): the shape Macros.lua's smart macros read, and one item of each list."""
    path = os.path.join(ROOT, "MacroItemData.lua")
    if not os.path.exists(path):
        return ["macro items: MacroItemData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    data, errors = ns["macroItems"], []
    if lupa.lua_type(data) != "table":
        return ["macro items: MacroItemData.lua sets no ns.macroItems"]
    known = {"potions": (929, 7), "stones": (5512, 7), "bandages": (1251, 4), "meals": (4540, 7)}
    for name, (item, size) in known.items():
        rows = data[name]
        if lupa.lua_type(rows) != "table":
            errors.append(f"macro items: {name} missing")
            continue
        if rows[item] is None:
            errors.append(f"macro items: {name} doesn't list item {item}")
        for key, row in rows.items():
            values = [row[i] for i in range(1, size + 1)]
            where = values.pop()
            if any(not isinstance(v, (int, float)) or v < 0 for v in values):
                errors.append(f"macro items: {name}[{key}] needs {size - 1} numbers of 0 or more")
            elif not (where is False or where == "pvp" or type(where) is int):
                errors.append(f"macro items: {name}[{key}] names no place it works ({where!r})")
    for name in ("stoneLocks", "petFood"):
        if lupa.lua_type(data[name]) != "table":
            errors.append(f"macro items: {name} missing")
    return errors


def quest_flight_checks():
    """QuestFlightData.lua (tools/questflights.py): matches the game reference; every flight point stands on a
    map with a world position, links to known flight points and names a faction; the route's flight names exist."""
    path = os.path.join(ROOT, "QuestFlightData.lua")
    if not os.path.exists(path):
        return ["quest flights: QuestFlightData.lua missing"]
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import questflights
    errors = []
    if open(path, encoding="utf-8").read().replace("\r\n", "\n") != questflights.build():
        errors.append("quest flights: QuestFlightData.lua is out of date: run tools/questflights.py")
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    nodes, world = ns["questFlightNodes"], ns["questWorld"]
    if lupa.lua_type(nodes) != "table" or lupa.lua_type(world) != "table":
        return errors + ["quest flights: QuestFlightData.lua sets no ns.questFlightNodes / ns.questWorld"]
    names = set()
    for node, d in nodes.items():
        where = "quest flights %s" % node
        name = d[1]
        if not isinstance(name, str) or any(ord(c) > 127 for c in name):
            errors.append(where + ": bad name")
        names.add(name)
        if d[2] not in ("A", "H", "AH"):
            errors.append(where + ": bad faction %r" % (d[2],))
        if world[d[3]] is None:
            errors.append(where + ": map %s has no world position" % d[3])
        if not all(isinstance(v, (int, float)) and 0 <= v <= 100 for v in (d[4], d[5])):
            errors.append(where + ": position outside the map")
        for link in d[6].values():
            if nodes[link] is None:
                errors.append(where + ": links to unknown flight point %s" % link)
    # The route's flight steps name flight points as the flight map shows them.
    for path in sorted(set(glob.glob(os.path.join(ROOT, "Quest*Data.lua")) + glob.glob(os.path.join(ROOT, "QuestData*.lua"))
                           + glob.glob(os.path.join(ROOT, "QuestDungeonData*.lua")) + glob.glob(os.path.join(ROOT, "QuestHorde*.lua")))):
        text = open(path, encoding="utf-8").read()
        for m in re.finditer(r'taxi\("(?:getfp|fly)", [^,]+, "([^"]+)"', text):
            if m.group(1) not in names:
                errors.append("quest flights: %s names flight point %r, which the game doesn't have"
                              % (os.path.basename(path), m.group(1)))
    return errors


def quest_danger_checks():
    """QuestDangerData.lua (tools/questdanger.py): map -> { name, low, high, kind, friendly, spots = { x, y, ... } }."""
    errors = []
    path = os.path.join(ROOT, "QuestDangerData.lua")
    if not os.path.exists(path):
        return ["quest danger: QuestDangerData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    danger = ns["questDanger"]
    if lupa.lua_type(danger) != "table":
        return ["quest danger: QuestDangerData.lua sets no ns.questDanger"]
    for map_id, entries in danger.items():
        if not isinstance(map_id, int) or lupa.lua_type(entries) != "table":
            errors.append("quest danger %s: expected [mapID] = { creatures }" % map_id)
            continue
        for d in entries.values():
            where = "quest danger %s %s" % (map_id, d[1])
            name, low, high, kind, friendly, spots = d[1], d[2], d[3], d[4], d[5], d["spots"]
            if not isinstance(name, str) or not name.strip() or any(ord(c) > 127 for c in name):
                errors.append(where + ": bad name")
            if not (isinstance(low, int) and isinstance(high, int) and 1 <= low <= high <= 60):
                errors.append(where + ": bad levels")
            if kind not in ("elite", "rareelite", "boss", "rare"):
                errors.append(where + ": bad kind %r" % (kind,))
            if not isinstance(friendly, str) or set(friendly) - set("AH"):
                errors.append(where + ": bad faction letters")
            values = list(spots.values()) if lupa.lua_type(spots) == "table" else []
            if not values or len(values) % 2 or any(not isinstance(v, (int, float)) or not 0 <= v <= 100 for v in values):
                errors.append(where + ": spots must be x, y pairs in 0-100")
    return errors


def farm_spot_checks():
    """GoldFarmSpots.lua (tools/farmspots.py): every gold farm of GoldFarmData.lua has spawn spots
    { uiMap, x, y, spawns } for the farm guide's arrow, and no spot names a farm the data lacks."""
    errors = []
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    for name in ("GoldFarmData.lua", "GoldFarmSpots.lua"):
        path = os.path.join(ROOT, name)
        if not os.path.exists(path):
            return ["farm spots: %s missing" % name]
        lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                    lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    farms, spots = ns["GOLD_FARMS"], ns["GOLD_FARM_SPOTS"]
    if lupa.lua_type(farms) != "table" or lupa.lua_type(spots) != "table":
        return ["farm spots: GoldFarmSpots.lua sets no ns.GOLD_FARM_SPOTS"]
    keys = set()
    for f in farms.values():
        key = f["key"]
        keys.add(key)
        list_ = spots[key]
        if lupa.lua_type(list_) != "table" or len(list_) == 0:
            errors.append("farm spots %s: no spawn spots (rerun tools/farmspots.py)" % key)
            continue
        for s in list_.values():
            m, x, y, n = (s[i] for i in range(1, 5))
            if not isinstance(m, int) or not all(isinstance(v, (int, float)) and 0 < v < 100 for v in (x, y)) or not isinstance(n, int) or n < 1:
                errors.append("farm spots %s: bad spot %r" % (key, (m, x, y, n)))
    for key in spots.keys():
        if key not in keys:
            errors.append("farm spots %s: no such farm in GoldFarmData.lua" % key)
    return errors


def quest_service_checks():
    """QuestServiceData.lua (tools/questservices.py): { name, map, x, y, faction, services, teaches } rows and
    mailboxes per map, for the step window's Find button; Innkeeper Farley in Goldshire is an innkeeper."""
    errors = []
    path = os.path.join(ROOT, "QuestServiceData.lua")
    if not os.path.exists(path):
        return ["quest services: QuestServiceData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    rows, mail = ns["serviceNPCs"], ns["serviceMailboxes"]
    if lupa.lua_type(rows) != "table" or lupa.lua_type(mail) != "table":
        return ["quest services: QuestServiceData.lua sets no ns.serviceNPCs / ns.serviceMailboxes"]
    farley = False
    for r in rows.values():
        name, map_id, x, y, faction, letters, teaches = (r[i] for i in range(1, 8))
        where = "quest services %s" % (name,)
        if not isinstance(name, str) or not name.strip() or any(ord(c) > 127 for c in name):
            errors.append(where + ": bad name")
        if not isinstance(map_id, int) or not all(isinstance(v, (int, float)) and 0 < v < 100 for v in (x, y)):
            errors.append(where + ": bad spot")
        if faction not in ("A", "H", "AH"):
            errors.append(where + ": bad faction %r" % (faction,))
        if not isinstance(letters, str) or not letters or set(letters) - set("RVFIBASGONT"):
            errors.append(where + ": bad services %r" % (letters,))
        if not isinstance(teaches, str) or bool(teaches) != ("T" in (letters or "")):
            errors.append(where + ": a trainer names what it teaches, nothing else does")
        if name == "Innkeeper Farley" and map_id == 1429 and "I" in letters:
            farley = True
    if not farley:
        errors.append("quest services: Innkeeper Farley (Elwynn Forest) is no innkeeper")
    for map_id, spots in mail.items():
        values = list(spots.values()) if lupa.lua_type(spots) == "table" else []
        if not isinstance(map_id, int) or not values or len(values) % 2:
            errors.append("quest services: mailboxes on %s must be x, y pairs" % (map_id,))
    return errors


def quest_npc_checks():
    """QuestNPCData.lua (tools/questnpcs.py): quest ID -> { start, finish, mob, by = { [name] = id } }
    creature IDs for the step window's portrait; positive integers, no other keys, and quest 783 has its giver and finisher."""
    errors = []
    path = os.path.join(ROOT, "QuestNPCData.lua")
    if not os.path.exists(path):
        return ["quest npcs: QuestNPCData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    npcs = ns["questNPCs"]
    if lupa.lua_type(npcs) != "table":
        return ["quest npcs: QuestNPCData.lua sets no ns.questNPCs"]
    for quest, entry in npcs.items():
        where = "quest npcs %s" % quest
        if not isinstance(quest, int) or lupa.lua_type(entry) != "table":
            errors.append(where + ": expected [questID] = { start, finish, mob }")
            continue
        for key, value in entry.items():
            if key == "by" and lupa.lua_type(value) == "table":
                for name, npc in value.items():
                    if not isinstance(name, str) or not isinstance(npc, int) or npc <= 0:
                        errors.append(where + ": bad by[%r] = %r" % (name, npc))
            elif key not in ("start", "finish", "mob") or not isinstance(value, int) or value <= 0:
                errors.append(where + ": bad field %r = %r" % (key, value))
    first = npcs[783]
    if lupa.lua_type(first) != "table" or not first["start"] or not first["finish"]:
        errors.append("quest npcs: quest 783 (A Threat Within) needs its giver and finisher")
    return errors


def quest_mob_checks():
    """QuestMobData.lua (tools/questmobs.py): quest ID -> 1-6 ASCII creature names a macro can target."""
    errors = []
    path = os.path.join(ROOT, "QuestMobData.lua")
    if not os.path.exists(path):
        return ["quest mobs: QuestMobData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    mobs = ns["questMobs"]
    if lupa.lua_type(mobs) != "table":
        return ["quest mobs: QuestMobData.lua sets no ns.questMobs"]
    for quest, names in mobs.items():
        where = "quest mobs %s" % quest
        if not isinstance(quest, int) or lupa.lua_type(names) != "table":
            errors.append(where + ": expected [questID] = { names }")
            continue
        values = list(names.values())
        if not 1 <= len(values) <= 6:
            errors.append(where + ": %d names (1-6 expected)" % len(values))
        for name in values:
            if not isinstance(name, str) or not name.strip() or any(ord(c) > 127 for c in name) or re.search(r"[\n/;]", name):
                errors.append(where + ": bad creature name %r" % (name,))
    return errors


def quest_shop_checks():
    """QuestShopData.lua (tools/questshop.py): quest ID -> 1-6 { itemID, count } vendor-only items."""
    errors = []
    path = os.path.join(ROOT, "QuestShopData.lua")
    if not os.path.exists(path):
        return ["quest shop: QuestShopData.lua missing"]
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    shop = ns["questShop"]
    if lupa.lua_type(shop) != "table":
        return ["quest shop: QuestShopData.lua sets no ns.questShop"]
    for quest, items in shop.items():
        where = "quest shop %s" % quest
        if not isinstance(quest, int) or lupa.lua_type(items) != "table":
            errors.append(where + ": expected [questID] = { { itemID, count } }")
            continue
        pairs = list(items.values())
        if not 1 <= len(pairs) <= 6:
            errors.append(where + ": %d items (1-6 expected)" % len(pairs))
        for pair in pairs:
            values = list(pair.values()) if lupa.lua_type(pair) == "table" else []
            if (len(values) != 2 or not isinstance(values[0], int) or values[0] < 1
                    or not isinstance(values[1], int) or not 1 <= values[1] <= 100):
                errors.append(where + ": bad item entry %r" % (values,))
    spices = shop[1218]
    if lupa.lua_type(spices) != "table" or [list(p.values()) for p in spices.values()] != [[3713, 3]]:
        errors.append("quest shop: quest 1218 (Soothing Spices) should hold { 3713, 3 }")
    return errors


def gold_farm_checks():
    """GoldFarmData.lua (hand-written): the fields AuctionFarms.lua reads, ASCII text, an ID on every
    drop and skin (one ID per item name), skins that share one corpse, coin and vendor loot in copper,
    gathering farms naming a profession."""
    errors = []
    path = os.path.join(ROOT, "GoldFarmData.lua")
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = lua.table()
    lua.execute("local f = ...; f('LevelingCodex', select(2, ...))",
                lua.eval("loadstring")(open(path, encoding="utf-8").read()), ns)
    farms = ns["GOLD_FARMS"]
    if lupa.lua_type(farms) != "table":
        return ["gold farms: GoldFarmData.lua sets no ns.GOLD_FARMS"]
    keys, names = set(), {}
    for f in farms.values():
        key = f["key"]
        where = "gold farm %s" % key
        if not isinstance(key, str) or key in keys:
            errors.append(where + ": missing or repeated key")
        keys.add(key)
        for field in ("name", "zone", "where", "note"):
            v = f[field]
            if v is None and field == "note":
                continue
            if not isinstance(v, str) or not v or any(ord(c) > 126 for c in v):
                errors.append(where + ": %s must be ASCII text" % field)
        lo, hi = f["lo"], f["hi"]
        if not (isinstance(lo, int) and isinstance(hi, int) and 1 <= lo <= hi <= 60):
            errors.append(where + ": levels %r-%r" % (lo, hi))
        sides = f["sides"]
        if sides is not None:
            whole = str(f["zone"]).lower()
            for side in ("A", "H"):
                for part in re.split(r", | or ", str(sides[side])):
                    if part.lower() not in whole:
                        errors.append(where + ": sides.%s names %s, which zone doesn't" % (side, part))
        if f["faction"] not in ("A", "H", "AH"):
            errors.append(where + ": faction %r" % f["faction"])
        kind = f["kind"]
        if kind not in ("mobs", "ore", "herbs", "fish"):
            errors.append(where + ": kind %r" % kind)
        if kind != "mobs" and (f["prof"] is None or f["skill"] is None):
            errors.append(where + ": a gathering farm needs prof and skill")
        if kind != "mobs" and (f["coin"] or f["loot"] or f["skins"]):
            errors.append(where + ": coin, loot and skins are for mob farms")
        for old in ("humanoid", "greys", "skin"):
            if f[old] is not None:
                errors.append(where + ": %s is no longer read" % old)
        for field, most in (("coin", 1500), ("loot", 2500)):
            v = f[field]
            if v is not None and (not isinstance(v, int) or not 1 <= v <= most):
                errors.append(where + ": %s %r copper a kill" % (field, v))
        if kind == "mobs" and f["loot"] is None:
            errors.append(where + ": no loot (what a vendor pays for the unlisted drops)")
        if not isinstance(f["kills"], int) or not 10 <= f["kills"] <= 300:
            errors.append(where + ": kills an hour %r" % f["kills"])
        skins = f["skins"]
        share = 0
        for sk in (skins.values() if skins is not None else ()):
            name, part, id_ = sk[1], sk[2], sk[3]
            if not isinstance(name, str) or not isinstance(part, (int, float)) or not 0 < part <= 1 or not isinstance(id_, int):
                errors.append(where + ": bad skin %r" % ([name, part, id_],))
                continue
            share += part
            if names.setdefault(name, id_) != id_:
                errors.append(where + ": %s has ID %d here and %d elsewhere" % (name, id_, names[name]))
        if share > 1.001:
            errors.append(where + ": skins add up to %.2f a corpse" % share)
        drops = f["drops"]
        if lupa.lua_type(drops) != "table" or not len(drops):
            errors.append(where + ": no drops")
            continue
        for d in drops.values():
            name, per, id_ = d[1], d[2], d[3]
            if not isinstance(name, str) or not isinstance(per, (int, float)) or not 0 < per <= 5 or not isinstance(id_, int):
                errors.append(where + ": bad drop %r" % ([name, per, id_],))
                continue
            if d[4] is not None and (kind == "mobs" or not isinstance(d[4], int) or not f["skill"] < d[4] <= 300):
                errors.append(where + ": %s needs skill %r on a farm for skill %r" % (name, d[4], f["skill"]))
            up = d["up"]
            if up is not None and not (kind != "mobs" and isinstance(up[1], int) and (d[4] or f["skill"]) < up[1] <= 300 and per < up[2] <= 5):
                errors.append(where + ": %s's `up` must give more from a higher skill" % name)
            if names.setdefault(name, id_) != id_:
                errors.append(where + ": %s has ID %d here and %d elsewhere" % (name, id_, names[name]))
    if len(keys) < 40:
        errors.append("gold farms: only %d farms" % len(keys))
    return errors


PROF_KEYS = ("BLACKSMITHING", "MINING", "TAILORING", "ENCHANTING", "HERBALISM", "SKINNING", "LEATHERWORKING", "ALCHEMY",
             "ENGINEERING", "FIRST_AID", "COOKING", "FISHING")


def prof_shape_checks():
    """ProfessionData.lua: the fields the addon reads, ASCII text, Mining steps naming real veins and smelts."""
    errors, warnings = [], []
    path = os.path.join(ROOT, "ProfessionData.lua")
    if not os.path.exists(path):
        return ["professions: ProfessionData.lua missing"], warnings
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    data = gamedata.load_profdata(path)
    if not isinstance(data, dict):
        return ["professions: ProfessionData.lua sets no LevelingCodexProfessions"], warnings

    def strings(x, where):
        if isinstance(x, str):
            if any(ord(c) > 127 for c in x):
                errors.append("professions %s: non-ASCII text: %s" % (where, x[:60]))
        elif isinstance(x, dict):
            for k, v in x.items():
                strings(v, where)
        elif isinstance(x, list):
            for v in x:
                strings(v, where)
    _, pns = load_addon_file("ProfessionPlaces.lua")
    world = load_addon_file("QuestFlightData.lua")[1].questWorld
    places, trainers = {}, {}
    for name, p in (pns.PROF_PLACES or {}).items():
        places[name] = p
        faction, m, x, y, zone = p[1], p[2], p[3], p[4], p[5]
        if faction not in ("A", "H", "AH") or not world[m] or not (0 < x < 100 and 0 < y < 100) or not zone:
            errors.append("professions: place %s needs a faction (A, H or AH), a known map, a spot and a zone" % name)
    for key in (pns.PROF_TRAINERS or {}):
        trainers[key] = list((pns.PROF_TRAINERS[key] or {}).values())
    for key in (pns.PROF_STARTERS or {}):
        if key not in PROF_KEYS:
            errors.append("professions: PROF_STARTERS has an unknown profession %s" % key)
        trainers.setdefault(key, []).extend(list(pns.PROF_STARTERS[key].values()))
    for key in (pns.PROF_JUNIORS or {}):
        juniors = list(pns.PROF_JUNIORS[key].values())
        sides = [places[n][1] for n in juniors if n in places]
        if key not in PROF_KEYS or sides.count("A") != 3 or sides.count("H") != 3:
            errors.append("professions: PROF_JUNIORS %s needs a known profession and three trainers a side" % key)
        for e in (data.get(key) or {}).get("tiers") or []:
            if set(e.get("at") or []) & set(juniors):
                errors.append("professions %s: %s names a junior trainer, who only teaches Apprentice" % (key, e.get("name")))
        trainers.setdefault(key, []).extend(juniors)
    for key in PROF_KEYS:
        P = data.get(key)
        if not isinstance(P, dict):
            errors.append("professions: no %s" % key)
            continue
        strings(P, key)
        for f in ("name", "skillLine", "icon", "tiers", "steps"):
            if not P.get(f):
                errors.append("professions %s: missing %s" % (key, f))
        for t in P.get("tiers") or []:
            for f in ("name", "cap", "skill", "level", "where"):
                if t.get(f) in (None, ""):
                    errors.append("professions %s: tier %s missing %s" % (key, t.get("name"), f))
            # banner rows are one line (about 60 characters): a longer `where` needs a `short`
            if len(t.get("short") or t.get("where") or "") > 60:
                errors.append("professions %s: tier %s: banner text over 60 characters, add a short `short`" %
                              (key, t.get("name")))
        veins = {v.get("name") for v in P.get("veins") or []}
        herbs = P.get("herbs") or []
        herb_names = {h.get("name") for h in herbs}
        if key == "HERBALISM":
            if len(herbs) != 28 or len(herb_names) != 28:
                errors.append("professions HERBALISM: expected 28 distinct standard herbs")
            if [(t.get("skill"), t.get("cap"), t.get("level")) for t in P.get("tiers") or []] != [
                (1, 75, 1), (50, 150, 1), (125, 225, 1), (200, 300, 1)
            ]:
                errors.append("professions HERBALISM: incorrect training tiers")
            if {c.get("name") for c in P.get("camp") or []} != {"Incense Candle", "Greenhouse", "Seed Hybridizer"}:
                errors.append("professions HERBALISM: missing camp objects")
            for h in herbs:
                if not all(h.get(f) for f in ("name", "item", "icon", "skill", "yellow", "green", "grey", "zones")):
                    errors.append("professions HERBALISM: incomplete herb %s" % h.get("name"))
        smelts = {s.get("name") for s in P.get("smelt") or []}
        for s in P.get("steps") or []:
            where = "professions %s step %s-%s" % (key, s.get("from"), s.get("to"))
            if not isinstance(s.get("from"), int) or not isinstance(s.get("to"), int) or s["from"] >= s["to"]:
                errors.append(where + ": needs from < to")
            if key == "MINING":
                if not s.get("title"):
                    errors.append(where + ": missing title")
                for v in s.get("veins") or []:
                    if v not in veins:
                        errors.append(where + ": vein '%s' is not in the veins list" % v)
                for v in s.get("smelt") or []:
                    if v not in smelts:
                        errors.append(where + ": smelt '%s' is not in the smelt list" % v)
            elif key == "HERBALISM":
                if not s.get("title") or not s.get("herbs") or any(h not in herb_names for h in s["herbs"]):
                    errors.append(where + ": requires a title and known herbs")
            elif key in ("SKINNING", "FISHING"):
                if not all(s.get(f) for f in ("title", "icon", "zones", "note")):
                    errors.append(where + ": requires a title, icon, zones and note")
                zones = s.get("zones") or {}
                if not zones.get("All") and not (zones.get("Alliance") and zones.get("Horde")):
                    errors.append(where + ": missing a route for one or both factions")
            else:
                for f in ("name", "spell", "icon", "yellow", "grey", "mats", "learn", "source"):
                    if s.get(f) in (None, ""):
                        errors.append(where + ": missing %s" % f)
        for v in P.get("veins") or []:
            for f in ("name", "skill", "ore", "icon", "zones"):
                if not v.get(f):
                    errors.append("professions %s vein %s: missing %s" % (key, v.get("name"), f))
        # parts: items the profession makes for its own recipes (Tailoring's bolts)
        for p in P.get("parts") or []:
            for f in ("name", "plural", "spell", "icon", "yellow", "grey", "mats", "makes", "learn", "source"):
                if p.get(f) in (None, ""):
                    errors.append("professions %s part %s: missing %s" % (key, p.get("name"), f))
        # rods (Enchanting): the tool each step needs
        rods = {r.get("name") for r in P.get("rods") or []}
        for r in P.get("rods") or []:
            for f in ("name", "category", "mask", "spell", "icon", "yellow", "grey", "mats", "learn", "source"):
                if r.get(f) in (None, ""):
                    errors.append("professions %s rod %s: missing %s" % (key, r.get("name"), f))
        for p in P.get("parts") or []:
            if p.get("rod") and p["rod"] not in rods:
                errors.append("professions %s part %s: rod %s is not in the rods list" % (key, p.get("name"), p["rod"]))
        for s in P.get("steps") or []:
            if s.get("rod") and s["rod"] not in rods:
                errors.append("professions %s step %s-%s: rod %s is not in the rods list" % (key, s.get("from"), s.get("to"), s["rod"]))
        bands = (P.get("disenchant") or {}).get("bands") or []
        if P.get("disenchant"):
            at = 5
            for b in bands:
                if b.get("from") != at or not isinstance(b.get("to"), int) or b["to"] < b["from"]:
                    errors.append("professions %s: disenchant item levels must run 5-99 without gaps (at %s)" % (key, b.get("from")))
                    break
                for f in ("dust", "essence"):
                    if not b.get(f):
                        errors.append("professions %s: disenchant band %s-%s missing %s" % (key, b.get("from"), b.get("to"), f))
                at = b["to"] + 1
            if at != 100:
                errors.append("professions %s: disenchant item levels must run 5-99 without gaps (end %s)" % (key, at - 1))
        # `at`: NPCs with a known spot (ProfessionPlaces.lua), for your faction's card line and the arrow
        for kind, entries in (("tier", P.get("tiers") or []), ("step", P.get("steps") or []),
                              ("part", P.get("parts") or []), ("rod", P.get("rods") or [])):
            for e in entries:
                for name in e.get("at") or []:
                    if name not in places:
                        errors.append("professions %s %s %s: `at` names %s, who isn't in ProfessionPlaces.lua" %
                                      (key, kind, e.get("name"), name))
        for name in trainers.get(key) or []:
            if name not in places:
                errors.append("professions %s: PROF_TRAINERS or PROF_STARTERS names %s, who isn't in PROF_PLACES" % (key, name))
        cloth = P.get("cloth") or []
        for c in cloth:
            for f in ("name", "icon", "levels", "zones"):
                if not c.get(f):
                    errors.append("professions %s cloth %s: missing %s" % (key, c.get("name"), f))
            for side, zones in (c.get("zones") or {}).items():
                if not isinstance(zones, list) or not all(isinstance(z, str) for z in zones):
                    errors.append("professions %s cloth %s: zones %s must be a list of names" % (key, c.get("name"), side))
        if cloth:
            names = {c.get("name") for c in cloth}
            for p in P.get("parts") or []:
                first = (p.get("mats") or [[None]])[0][0]
                if first not in names:
                    errors.append("professions %s: part %s: %s is not in the cloth list" % (key, p.get("name"), first))
    return errors, warnings


def load_addon_file(name, ns=None):
    """Run one addon file in a fresh Lua state with (addonName, ns); returns ns."""
    lua = lupa.LuaRuntime(unpack_returned_tuples=True, encoding="utf-8")
    ns = ns if ns is not None else lua.table()
    f = lua.execute("return function(src) return loadstring(src) end")(open(os.path.join(ROOT, name), encoding="utf-8").read())
    f("LevelingCodex", ns)
    return lua, ns


def talent_tree_checks():
    """TalentTreeData.lua: generated from the reference by `tools/gamedata.py talentdata`, the full
    talent trees the Talents tab and the custom path editor draw."""
    errors = []
    path = os.path.join(ROOT, "TalentTreeData.lua")
    if not os.path.exists(path):
        return ["talent tree: TalentTreeData.lua missing (python tools/gamedata.py talentdata)"]
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    if os.path.exists(gamedata.REF) and open(path, encoding="utf-8").read() != gamedata.talentdata_text(gamedata.load_reference()):
        errors.append("talent tree: TalentTreeData.lua is stale (python tools/gamedata.py talentdata)")
    _, ns = load_addon_file("TalentTreeData.lua")
    trees = ns.talentTrees
    if trees is None:
        return errors + ["talent tree: no ns.talentTrees"]
    for cls in CLASSES:
        t = trees[cls]
        if t is None or len(t.tabs) != 3:
            errors.append("talent tree %s: needs 3 tabs" % cls)
            continue
        talents = [t.talents[i] for i in range(1, len(t.talents) + 1)]
        keys = [(x.tab, x.row, x.col) for x in talents]
        if keys != sorted(keys):
            errors.append("talent tree %s: talents not sorted by tab, row, column" % cls)
        rows = {x.name: x.row for x in talents}
        for x in talents:
            # the game's edges run both ways (Hunter: Bestial Wrath "opens" Intimidation, two rows up);
            # a prerequisite in a later row can never come first
            for pn in x.prereq.values():
                if rows.get(pn, 0) > x.row:
                    errors.append("talent tree %s: %s lists %s (a later row) as a prerequisite" % (cls, x.name, pn))
            if any(ord(c) > 126 for c in (x.tip or "") + x.name):
                errors.append("talent tree %s: %s has non-ASCII text" % (cls, x.name))
            if any(c in (x.tip or "") for c in "${}"):
                errors.append("talent tree %s: %s's tooltip has unresolved game formula text: %s" % (cls, x.name, x.tip))
            if not x.icon or not x.max:
                errors.append("talent tree %s: %s needs an icon and max" % (cls, x.name))
    def find(cls, name):
        t = trees[cls]
        for i in range(1, len(t.talents) + 1):
            if t.talents[i].name == name:
                return t.talents[i]
    ms = find("WARRIOR", "Mortal Strike")
    if not ms or (ms.tab, ms.row, ms.col, ms.req) != (1, 7, 2, 30) or list(ms.prereq.values()) != ["Sweeping Strikes"]\
            or [2, 48] not in [list(r.values()) for r in ms.spell.values()]:
        errors.append("talent tree WARRIOR: Mortal Strike should be Arms row 7 col 2, 30 points, after Sweeping Strikes, rank 2 at 48")
    # The client parks an old copy of these off the canvas but has a real node too: they must show.
    hs, lr = find("PRIEST", "Holy Specialization"), find("HUNTER", "Lightning Reflexes")
    if not hs or (hs.tab, hs.row, hs.col) != (2, 1, 3) or not lr or (lr.tab, lr.row, lr.col) != (3, 6, 3):
        errors.append("talent tree: Holy Specialization (Holy row 1 col 3) and Lightning Reflexes (Survival row 6 col 3) must show")
    if find("HUNTER", "Improved Serpent Sting"):
        errors.append("talent tree: hidden talent Improved Serpent Sting must be left out")
    return errors


def path_macro_checks():
    """PathMacros.lua: every talent path's macro set goes through tools/gamedata.py's macro audit with game_checks
    (gamedata.audit). Here: the file loads, and the audit itself catches a broken set."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    if not os.path.exists(gamedata.REF):
        return []
    if not hasattr(gamedata, "load_path_macros") or not os.path.exists(gamedata.PATH_MACROS):
        return ["path macros: PathMacros.lua or tools/gamedata.py load_path_macros missing"]
    errors = []
    sets, old = gamedata.load_path_macros()
    if not isinstance(sets, dict) or not isinstance(old, dict):
        return ["path macros: ns.PATH_MACROS and ns.OLD_MACRO_BODIES must be tables by class"]
    ref, data, paths = gamedata.load_reference(), gamedata.load_data(), gamedata.load_paths()
    fight = dict(name="Fight", title="Fight", icon="ability_warrior_savageblow", lo=1, hi=60, pad="RT+A", kb="1",
                 body="#showtooltip\n/startattack\n/cast Heroic Strike", tips=["Attack and queue Heroic Strike."])

    def errs(ms):
        res = gamedata.audit({"WARRIOR": data["WARRIOR"]}, ref, "WARRIOR", paths=paths,
                             path_macros={"WARRIOR": {"arms": ms}}, draft=True)
        return [m for _, lvl, m in res if lvl == "error" and m.startswith("path arms")]
    if errs([fight]):
        errors.append("path macros: the audit flags a good Arms set: %s" % errs([fight]))
    broken = [
        ("a body over 255 characters", [dict(fight, body="/cast Heroic Strike\n" * 14)], "max 255"),
        ("two macros on one button", [fight, dict(fight, name="Rend", body="/cast Rend", kb="2")], "both use it"),
        ("a talent spell the path never takes", [fight, dict(fight, name="Thirst", body="/cast Bloodthirst", pad="RT+B", kb="2")],
         "only learned at 99"),
        ("a castsequence step before it is learned", [dict(fight, body="/castsequence Rend, Overpower")], "the sequence stalls"),
        ("versions that overlap", [dict(fight, hi=30), dict(fight, lo=20)], "overlap"),
        ("a known: ID the class doesn't have", [dict(fight, body="/cast [known:123456789] Rend")], "known:123456789"),
        ("non-ASCII tips", [dict(fight, tips=["Charge → Rend"])], "non-ASCII"),
    ]
    for what, ms, want in broken:
        if not any(want in m for m in errs(ms)):
            errors.append("path macros: the audit misses %s" % what)
    # the trainer list: a rank left out and a sentence in place of a spell are both errors
    visits = [dict(v, spells=[("Train new ranks." if s == "Rend (Rank 3)" else s) for s in v["spells"]])
              for v in data["WARRIOR"]["train"]]
    res = gamedata.audit({"WARRIOR": dict(data["WARRIOR"], train=visits)}, ref, "WARRIOR", paths=paths)
    said = " ".join(m for _, lvl, m in res if lvl == "error")
    if "Rend (Rank 3) (level" not in said or "is a sentence" not in said:
        errors.append("trainer list: the audit misses a rank left out or a sentence: %s" % said[:200])
    return errors


def talent_path_checks():
    """TalentPaths.lua: every spec path through the same rules as the Data.lua talent plan (tools/gamedata.py
    audit_paths), and the audit itself catches a broken path."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    if not os.path.exists(gamedata.REF):
        return []
    if not hasattr(gamedata, "audit_paths") or not os.path.exists(os.path.join(ROOT, "TalentPaths.lua")):
        return ["talent paths: TalentPaths.lua or tools/gamedata.py audit_paths missing"]
    ref, data = gamedata.load_reference(), gamedata.load_data()
    errors = ["talent paths %s: %s" % (c, m) for c, lvl, m in gamedata.audit_paths(gamedata.load_paths(), data, ref)
              if lvl == "error"]
    # the audit catches a broken path: Mortal Strike at 10, a missing level, an unknown role
    good = gamedata.load_paths()["WARRIOR"]
    arms = next(p for p in good if p["key"] == "arms")

    def flagged(path, want):
        paths ={"WARRIOR": [p for p in good if p["key"] != "arms"] + [path]}
        return any(want in m for _, lvl, m in gamedata.audit_paths(paths, data, ref) if lvl == "error")
    import copy
    early = copy.deepcopy(arms)
    early["plan"][0] = dict(early["plan"][0], name="Mortal Strike", tree="Arms", max=1, icon="ability_warrior_savageblow",
                            to=early["plan"][0]["from"])
    early["plan"].insert(1, dict(arms["plan"][0], **{"from": arms["plan"][0]["from"] + 1}))
    if not flagged(early, "needs 30 points in Arms"):
        errors.append("talent paths: the audit misses Mortal Strike before 30 points in Arms")
    gap = copy.deepcopy(arms)
    gap["plan"] = [p for p in gap["plan"] if not (p["from"] <= 37 <= p["to"])]
    if not flagged(gap, "level 37 has 0 points"):
        errors.append("talent paths: the audit misses a level without a point")
    pet = dict(copy.deepcopy(arms), role="Pet")
    if not flagged(pet, "role 'Pet'"):
        errors.append("talent paths: the audit misses an unknown role")
    return errors


def game_checks():
    """Data.lua against what the game client says (tools/reference/forever.json, built by tools/gamedata.py).

    Errors: the guide asks for something the game won't allow (a talent that isn't in the tree, a point
    before its tab or prerequisite is open, a cast sequence step not learned yet, a rank that doesn't exist).
    Warnings: probably wrong (a level or icon that differs from the game)."""
    sys.path.insert(0, os.path.join(ROOT, "tools"))
    import gamedata
    if not os.path.exists(gamedata.REF):
        return [], ["game: no tools/reference/forever.json yet (python tools/gamedata.py build)"]
    ref = gamedata.load_reference()
    res = gamedata.audit(gamedata.load_data(), ref)
    tag = "game %s" % ref.get("build")
    errors = ["%s %s: %s" % (tag, c, m) for c, lvl, m in res if lvl == "error"]
    warnings = ["%s %s: %s" % (tag, c, m) for c, lvl, m in res if lvl == "warn"]
    # the profession part of the reference: a few recipes whose colours and reagents are known
    profs = ref.get("professions") or {}
    want = [("Blacksmithing", "Rough Sharpening Stone", 15, 55, [["Rough Stone", 1]]),
            ("Blacksmithing", "Runed Copper Belt", 85, 125, [["Copper Bar", 10]]),
            ("Mining", "Smelt Gold", 170, 185, [["Gold Ore", 1]]),
            ("Mining", "Smelt Bronze", 65, 115, [["Copper Bar", 1], ["Tin Bar", 1]]),
            ("Tailoring", "Bolt of Silk Cloth", 110, 120, [["Silk Cloth", 4]]),
            ("Tailoring", "Runecloth Belt", 225, 255, [["Bolt of Runecloth", 3], ["Rune Thread", 1]]),
            ("Enchanting", "Dust to Motes", 10, 15, [["Strange Dust", 1]]),
            ("Enchanting", "Enchant Shield - Greater Stamina", 285, 325, [["Dream Dust", 6]]),
            ("Herbalism", "Incense Candle", 20, 20, [["Peacebloom", 1], ["Silverleaf", 1]]),
            ("Herbalism", "Greenhouse", 140, 140, [["Simple Wood", 2], ["Arthas' Tears", 1], ["Purple Lotus", 1]]),
            ("Herbalism", "Seed Hybridizer", 300, 300, [["Mountain Silversage", 4], ["Crystal Vial", 1], ["Runecloth", 2]])]
    for prof, name, y, g, mats in want:
        r = (profs.get(prof) or {}).get("recipes", {}).get(name)
        if not r or (r["yellow"], r["grey"], r["mats"]) != (y, g, mats):
            errors.append("%s reference: %s %s should be yellow %d grey %d %s, is %s" % (tag, prof, name, y, g, mats, r))
    # the client's own learn level (SkillLineAbility.MinSkillLineRank) where it sets one
    bs = (profs.get("Blacksmithing") or {}).get("recipes", {})
    if (bs.get("Rough Bronze Leggings") or {}).get("min") != 95 or "min" in (bs.get("Rough Sharpening Stone") or {"min": 0}):
        errors.append("%s reference: Rough Bronze Leggings should carry the client's min 95, Rough Sharpening Stone none" % tag)
    # learned with the profession (SkillLineAbility.AcquireMethod 1)
    if not ((profs.get("Tailoring") or {}).get("recipes", {}).get("Linen Bag") or {}).get("auto"):
        errors.append("%s reference: Tailoring's Linen Bag should be learned with the profession (auto)" % tag)
    # rods: a better rod counts for the lower ones (mask); Superior Defense needs only the Truesilver rod
    tsr = (ref.get("rods") or {}).get("Runed Truesilver Rod") or {}
    sd = ((profs.get("Enchanting") or {}).get("recipes", {}).get("Enchant Cloak - Superior Defense") or {})
    if (tsr.get("category"), tsr.get("mask")) != (376, 15) or sd.get("tool") != "Runed Truesilver Rod":
        errors.append("%s reference: Runed Truesilver Rod should be category 376 mask 15 and Superior Defense need it (%s, %s)" %
                      (tag, tsr, sd.get("tool")))
    profdata = gamedata.load_profdata()
    herbs = profs.get("Herbalism") or {}
    gathering = herbs.get("gathering") or {}
    if (herbs.get("skillLine") != 182 or gathering.get("icon") != "trade_herbalism"
            or gathering.get("items", {}).get("2447", {}).get("name") != "Peacebloom"
            or gathering.get("lockSkills", {}).get("29") != [1]
            or gathering.get("lockSkills", {}).get("1124") != [300]
            or not {"Zephras Isle", "Riverglades"} <= set(gathering.get("areas", []))):
        errors.append("%s reference: missing or incorrect Herbalism client evidence" % tag)
    for name, spell in (("Incense Candle", 1229705), ("Greenhouse", 1262980), ("Seed Hybridizer", 1263070)):
        if herbs.get("recipes", {}).get(name, {}).get("spell") != spell:
            errors.append("%s reference: %s should be spell %d" % (tag, name, spell))
    if profdata:
        for p, lvl, m in gamedata.audit_professions(profdata, ref):
            (errors if lvl == "error" else warnings).append("%s %s: %s" % (tag, p, m))
    errors += tool_checks(gamedata, ref, profdata, tag)
    for area, lvl, message in gamedata.audit_quests(ref):
        (errors if lvl == "error" else warnings).append("%s %s: %s" % (tag, area, message))
    return errors, warnings


def tool_checks(gamedata, ref, profdata, tag):
    """tools/gamedata.py itself: what `update` and the daily pull request report cover."""
    import copy
    import tempfile
    errors = []
    # `update` and `audit` run the profession audit too, and the report lists its rows
    full = getattr(gamedata, "full_audit", None)
    res = full(ref) if full else []
    if not any(c in PROF_KEYS for c, _, _ in res):
        errors.append("%s tools: update/audit leave out the profession audit" % tag)
    fd, path = tempfile.mkstemp(suffix=".md")
    os.close(fd)
    try:
        gamedata.write_report(path, ref, ref, "nothing", [("BLACKSMITHING", "warn", "a profession row")])
        text = open(path, encoding="utf-8").read()
    finally:
        os.remove(path)
    if "BLACKSMITHING" not in text or "a profession row" not in text:
        errors.append("%s tools: the daily report leaves out the profession audit" % tag)
    errors += update_audit_checks(gamedata, ref, tag)
    # recipe names the game gives to more than one spell are kept, and a step naming one is flagged
    bs = (ref.get("professions") or {}).get("Blacksmithing") or {}
    coif = (bs.get("clashes") or {}).get("Golden Scale Coif") or []
    if 3503 not in coif or len(coif) < 2:
        errors.append("%s reference: Blacksmithing clashes should list Golden Scale Coif's spells (3503 and more), have %s" %
                      (tag, coif))
    # plans: the item that teaches a recipe (ItemEffect trigger 6) and the skill it asks for
    rec = bs.get("recipes") or {}
    for name, item, skill in (("Imperial Plate Belt", "Plans: Imperial Plate Belt", 240),
                              ("Heavy Mithril Pants", "Plans: Heavy Mithril Pants", 185)):
        if (rec.get(name) or {}).get("plan") != {"item": item, "skill": skill}:
            errors.append("%s reference: %s should be taught by %s (skill %d), has %s" %
                          (tag, name, item, skill, (rec.get(name) or {}).get("plan")))
    # learned with the profession (SkillLineAbility.AcquireMethod 1), and points per craft when not 1
    if not (rec.get("Rough Sharpening Stone") or {}).get("auto") or (rec.get("Rough Bronze Leggings") or {}).get("auto"):
        errors.append("%s reference: Rough Sharpening Stone should be marked auto (learned with Blacksmithing), "
                      "Rough Bronze Leggings not" % tag)
    if profdata:
        fake = copy.deepcopy(ref)
        fr = fake["professions"]["Blacksmithing"]["recipes"]
        fr["Rough Bronze Leggings"]["skillups"] = 2
        fr["Rough Sharpening Stone"].pop("auto", None)
        fr["Rough Grinding Stone"]["auto"] = True
        msgs = [m for _, lvl, m in gamedata.audit_professions(profdata, fake) if lvl == "warn"]
        for name, what in (("Rough Bronze Leggings", "2 points"), ("Rough Sharpening Stone", "trainer"),
                           ("Rough Grinding Stone", "learned with")):
            if not any(name in m and what in m for m in msgs):
                errors.append("%s tools: the audit doesn't flag %s (%s)" % (tag, name, what))
    if profdata:
        fake = copy.deepcopy(ref)
        fake["professions"]["Blacksmithing"]["recipes"]["Rough Bronze Leggings"]["plan"] = {"item": "Plans: X", "skill": 90}
        msgs = [m for _, lvl, m in gamedata.audit_professions(profdata, fake) if lvl == "warn" and "Rough Bronze Leggings" in m]
        if not any("Plans: X" in m and "trainer" in m for m in msgs):
            errors.append("%s tools: a 'trainer' step whose recipe comes from a plan isn't flagged" % tag)
        if not any("Plans: X" in m and "90" in m for m in msgs):
            errors.append("%s tools: a step whose learn level differs from its plan's skill isn't flagged" % tag)
    if profdata:
        fake = copy.deepcopy(ref)
        fake["professions"]["Blacksmithing"]["clashes"] = {"Rough Bronze Leggings": [2668, 999999]}
        if not any(lvl == "warn" and "Rough Bronze Leggings" in m and "999999" in m
                   for _, lvl, m in gamedata.audit_professions(profdata, fake)):
            errors.append("%s tools: a step naming a recipe the game has twice isn't flagged" % tag)
    if profdata and profdata.get("HERBALISM") and ref.get("professions", {}).get("Herbalism", {}).get("gathering"):
        errors.extend(herbalism_tool_checks(gamedata, ref, profdata["HERBALISM"], tag))
    return errors


def update_audit_checks(gamedata, ref, tag):
    """`update` audits the reference as written to forever.json. A freshly built one keys quests.maps by
    number (JSON turns them into strings); auditing that in the 2026-11-13 daily run made every route map
    "unknown" and every route extent "differ from the client"."""
    import contextlib
    import copy
    import io
    import tempfile
    built = copy.deepcopy(ref)
    built["quests"]["maps"] = {int(key): value for key, value in built["quests"]["maps"].items()}
    names = ("latest_build", "fetch", "build_reference", "write_reference", "load_reference", "full_audit", "write_talentdata", "refresh_loot")
    saved = {name: getattr(gamedata, name) for name in names}
    audited, calls, trees_written = [], [], []
    fd, path = tempfile.mkstemp(suffix=".json")
    os.close(fd)
    argv = sys.argv
    trees = os.path.join(ROOT, "TalentTreeData.lua")
    before = os.stat(trees).st_mtime_ns if os.path.exists(trees) else None
    try:
        saved["write_reference"](ref, path)
        gamedata.latest_build = lambda: ref["build"]
        gamedata.fetch = lambda build, quiet=False: None
        gamedata.build_reference = lambda build: copy.deepcopy(built)
        gamedata.write_reference = lambda r, p=path: saved["write_reference"](r, p)
        gamedata.load_reference = lambda p=path: saved["load_reference"](p)
        gamedata.full_audit = lambda r, only=None: calls.append(r) or audited.extend(saved["full_audit"](r, "QUESTS")) or audited
        gamedata.write_talentdata = lambda r: trees_written.append(r)
        gamedata.refresh_loot = lambda r: None
        sys.argv = ["gamedata.py", "update"]
        with contextlib.redirect_stdout(io.StringIO()):
            gamedata.main()
    finally:
        sys.argv = argv
        for name, value in saved.items():
            setattr(gamedata, name, value)
        os.remove(path)
    # the harness never writes the repo: `update` rewrites TalentTreeData.lua for real
    if before is not None and os.stat(trees).st_mtime_ns != before:
        return ["%s tools: the harness's update check rewrote TalentTreeData.lua in the repo" % tag]
    if not trees_written:
        return ["%s tools: update doesn't regenerate TalentTreeData.lua" % tag]
    wrong = [m for _, lvl, m in audited if lvl == "error"]
    if not calls or wrong:
        return ["%s tools: update audits the freshly built reference, not the written one (%d quest errors, e.g. %s)" %
                (tag, len(wrong), wrong[:2])]
    return []


def herbalism_tool_checks(gamedata, ref, guide, tag):
    import copy
    errors = []
    fake = copy.deepcopy(ref)
    herbalism = fake["professions"]["Herbalism"]
    gathering = herbalism["gathering"]
    gathering["items"]["2447"] = {"name": "Wrong name", "icon": "wrong_icon"}
    gathering["lockSkills"]["29"] = [2]
    gathering["areas"].remove("Zephras Isle")
    del herbalism["recipes"]["Incense Candle"]
    herbalism["recipes"]["Greenhouse"]["plan"]["skill"] = 141
    messages = [msg for _, level, msg in gamedata.audit_professions({"HERBALISM": guide}, fake) if level == "error"]
    for needle in ("Peacebloom item", "Peacebloom icon", "Peacebloom skill", "Zephras Isle", "Incense Candle", "Greenhouse"):
        if not any(needle in msg for msg in messages):
            errors.append("%s Herbalism audit missed %s" % (tag, needle))
    changes = gamedata.diff(ref, fake)
    if not all(text in changes for text in ("HERBALISM", "herb item 2447", "herbalism lock 29", "Zephras Isle")):
        errors.append("%s Herbalism diff misses changed gathering evidence" % tag)
    del herbalism["gathering"]
    if "first Herbalism gathering data" not in gamedata.diff(fake, ref):
        errors.append("%s Herbalism diff misses initial gathering evidence" % tag)
    broken = copy.deepcopy(guide)
    broken["steps"][0]["herbs"] = ["Earthroot"]
    if not any(level == "error" and "no usable herb at skill 1" in msg
               for _, level, msg in gamedata.audit_professions({"HERBALISM": broken}, ref)):
        errors.append("%s Herbalism audit misses a gap within a gathering step" % tag)
    return errors


def main():
    # Run offline generator/engine units once in the parent, not once per Lua scenario.
    import unittest
    loot_units = unittest.defaultTestLoader.discover(HERE, pattern="test_loot*.py")
    if not unittest.TextTestRunner(verbosity=1).run(loot_units).wasSuccessful():
        return 1
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    args = sys.argv[1:]
    verbose = "-v" in args
    only = args[args.index("-k") + 1] if "-k" in args else None
    t0 = time.time()
    files, problems = toc_files()
    problems += bindings_checks()
    # "Interface\Icons" in Lua source is "InterfaceIcons" at runtime: paths need doubled backslashes
    for f in files:
        if os.path.basename(f).startswith("WalkData"):
            # packed bytes, not text. The release packager's bash filter drops these from every .lua file
            raw = open(f, "rb").read()
            lost = [c for c in (0, 1, 13, 127) if bytes([c]) in raw]
            if lost:
                problems.append("%s: raw bytes %s, which the release packager drops: write them as escapes (tools/walkmap/emit.py)" % (os.path.basename(f), lost))
            continue
        for n, line in enumerate(open(f, encoding="utf-8").read().splitlines(), 1):
            if re.search(r'"(Interface|Fonts)\\(?!\\)', line):
                problems.append("%s:%d: texture/font path needs \\\\ (doubled backslash)" % (os.path.basename(f), n))
    errors, warnings = data_checks()
    failed = list(problems) + list(errors)
    for p in problems + errors:
        print("FAIL", p)
    if not only:
        native_modules = unittest.defaultTestLoader.discover(HERE, pattern="test_native_modules.py")
        if not unittest.TextTestRunner(verbosity=1).run(native_modules).wasSuccessful():
            sys.exit(1)


    runs = []
    for minimal in (False, True):
        for scenario in ("lootTab", "lootGraphics", "lootCardViews", "lootDetailCards", "lootBrowse", "lootWeaponRoutes", "lootLevelAvailability", "lootCompareVerdicts", "lootInputBounds", "lootTracker", "lootTooltips", "lootScoreDetails", "lootTooltipStaysOpen", "lootPad", "lootTrackerPad", "lootCacheLate", "lootEquipCard", "lootEquipMace", "lootEquipShield", "lootEquipAuto", "lootBest", "lootBestSliced", "lootSlotSliced", "lootBestRules", "lootProfessionGear", "itemBook", "itemBookTools", "itemBookPad"):
            runs.append(("WARRIOR/%s/%s" % ("minimal" if minimal else "full", scenario), "WARRIOR", minimal, [scenario]))
        for loot_class in CLASSES:
            if loot_class != "WARRIOR":
                runs.append(("%s/%s/lootTab" % (loot_class, "minimal" if minimal else "full"), loot_class, minimal, ["lootTab"]))
    for minimal in (False, True):
        variant = "minimal" if minimal else "full"
        runs.append(("WARRIOR/%s/quests" % variant, "WARRIOR", minimal, ["login", "questStart"]))
        for scenario in ("questPrepAlliance", "questPrepHorde", "questPrepDungeonHorde") if minimal else ("questGuideSwitch", "questPrepAlliance", "questPrepHorde", "questPrepGear", "questPrepLiveGuide", "questPrepOnly", "questPrepGuidePack", "guidePackApi", "guidePackTrepStyle", "questPrepDungeon", "questPrepJourney"):
            runs.append(("WARRIOR/%s/quests-%s" % (variant, scenario), "WARRIOR", minimal, [scenario]))
        for scenario in ("questTabOverview", "questTabItinerary", "questTabDungeonStates", "questTabStagePreview", "questBoardIcons", "questBoardAreaMaps", "questBoardJourney", "questBoardDungeons", "questBoardSearch", "questBoardExternalGuide"):
            runs.append(("WARRIOR/%s/quests-" % variant + scenario, "WARRIOR", minimal, [scenario]))
        for scenario in (("questButtonMinimalLayout", "questButtonDragPreview") if minimal else
                         ("questButtonOptions", "questButtonSavedLayout", "questButtonInvalidLayout", "questButtonController",
                          "questButtonDragging", "questButtonDragPreview")):
            runs.append(("WARRIOR/%s/quests-" % variant + scenario, "WARRIOR", minimal, [scenario]))
        if minimal:
            runs.append(("WARRIOR/minimal/integration", "WARRIOR", True, ["questIntegrationMinimal"]))
        if not minimal:
            for scenario in ("questProgress", "questClassic", "questPastRoute", "questNavigation", "questTravelArrow",
                             "questRedridgeOverlap", "questObjectiveWaypoints", "questDuskwoodHandoff", "questDuskwoodZoneEntry",
                             "questDuskwoodDagger", "questSouthshoreForebodingPlans", "questRaleighDirections", "questMazenDirections", "questLevelingAuditRoutes", "questHordeMissedPickup", "questBrackenwallVenom",
                             "questRecorder",
                             "questController", "questSkyborne", "questWestfall", "questCatchup", "questLayout",
                             "questBind", "questGossip", "questFlights", "questDuskwood", "questLakeshireHandoff", "questItem", "questLarkorwiBait",
                             "questRace", "questRaceHuman", "questPassed", "questBreadcrumb",
                             "questWetlands", "questWetlandsTravel", "questWetlandsEnd", "questWetlandsEarly", "questWetlandsNoFossil", "questRouteEnd",
                             "questStranglethornRoad", "questStranglethornStockpile", "questWetlandsDig", "questStepChecklist", "questWetlandsAfterEarly",
                             "questWetlandsHarloPickup", "questTheramoreArrival", "questSwampShipment", "questDarkCouncilProgress",
                             "questRivergladesKroldokUnlock", "questBootyBayArrival", "questPowderfuseShipping", "questUnGoroPylonUnlock",
                             "questGelkisContinuation", "questNoCheckNotes",
                             "questSkycutterDalaranJoin", "questRagefireZeppelinRoundTrip", "questHordeCozyWestfallJoin",
                             "questWinterspringIronforgeJoin", "questHillsbradThunderBluffJoin",
                             "questStartDwarf", "questStartGnome", "questStartNightElf", "questStartSkyborne",
                             "questStartHordeOrc", "questStartHordeTroll", "questStartHordeTauren", "questStartHordeScourge", "questStartHordeSkyborne", "questHordeSkyborne", "questHordeBarrens", "questHordeSilverpine", "questHordeStranglethorn", "questHordeRouteEnd", "questHordeDungeon",
                             "questRoutePick", "questNoteOnce", "questNoteSaved", "questNoteLater",
                             "questClassSide", "questClassCatchup", "questWestfallDeed", "questQuarryKeg",
                             "questDetour", "questCrossZoneResume", "questZoneResume", "questLoginResume",
                             "questHistoryResume", "questAlternateRoutes", "questLochHistory", "questLochReady",
                             "questLochFlight", "questLochBingles", "questWestfallDetour", "questDetourLibrary",
                             "questDungeonContent", "questDungeonPlan", "questDungeonRank", "questGrey", "questLoginWetlandsLocal", "questAlternateSharedPickup", "questSouthshoreTurnin", "questPinCapacity", "questLibraryResume", "questRivergladesPreviewProgress", "questFlyAlreadyThere", "questRivergladesLeftovers", "questRivergladesStayOnChapter", "questRivergladesStayNoSave", "questRivergladesBothChapters", "questChapterChains", "questChapterChainsFromStart", "questChapterJoinFromStart", "questChapterChainsReload", "questReturnAfterHandins", "questChapterNotDoneEarlyStep", "questChapterChainsPick", "questRivergladesBothChaptersStarted", "questRivergladesBothChaptersTurnin", "questRivergladesHolyCandles", "questRivergladesWaterSample", "questReadyTurninHere", "questRivergladesGoodsBought", "questErrandLinks", "questRivergladesGoesDownSmooth", "questRivergladesNoPowderfuseFlight", "questRivergladesHolyCandlesNoObjectives", "questRivergladesHolyCandlesAgain", "questRivergladesHolyCandlesSaved", "questClaireCave", "questClaireCaveOnce", "questFlyTowns", "questSameCallToArms", "questSameStarfall", "questAzsharaGrindSkip", "questStarfallSkipped", "questLaterStopDone",
                             "questIntegrationAuto", "questIntegrationTracker", "questIntegrationDB", "questIntegrationNearest",
                             "questIntegrationNearestItem", "questIntegrationNearestPart", "questIntegrationNearestError",
                             "questIntegrationTrackerLive", "questIntegrationNearestFallback", "questIntegrationNearestCleared",
                             "questIntegrationArrowClamp", "questIntegrationNearestRetext", "questIntegrationNearestLateData",
                             "questIntegrationRecheck", "questIntegrationNearestEmptyText", "questIntegrationNearestEmptyName",
                             "questIntegrationNearestNoRows", "questIntegrationNearestNoScale", "questIntegrationNearestRoundTrip",
                             "questCorpse", "questTravelFlight", "questTravelBind", "questStepGossip", "nodeSparkleLeftovers", "questGrind", "questCleanup", "questAbandonAll", "questReward", "questRewardStale", "questRewardSlowPrice", "questRewardButtons", "questMobTarget", "questTargetMark",
                             "guidePageArt", "questMapPin", "questMapPinReload", "dungeonDoneBefore", "questSetupLevelled", "stepSound", "stepKinds", "stepUpNext", "stepXP", "questPortrait", "stepTitlePlate", "stepPortraitFade", "stepButtons", "stepComfort", "stepSetupWindow", "stepCompactNote", "stepScaleButtons", "stepScaleSaved", "stepPositionReset", "stepCompactDistance", "stepTitles", "questWarriorFangs", "questWarriorFangsNotTaken",
                             "questCarriedTurninNotTaken", "questCarriedTurninCarried",
                             "questStepTypes", "questTrainStep", "questTrainVisit", "questTrainPassed", "questPrereqPassed", "questLevelTooLow", "questVidere", "questVidereHorde", "questBuyItems", "questBuyUsedUp", "questBuyNotSkipped", "questUiHidden", "questFreshProgress", "arrowMove", "arrowArrival", "arrowColor", "minimapPins", "questArrowInstance", "minimapRoute", "minimapPath", "guideRowsLong", "guideRowsFade", "worldMapPins", "worldMapLine", "guideRewards", "questDuskwoodFlanks", "stepProgress", "stepPolish", "questTabViews", "questWaypoints", "questWindowExtras",
                             "questArrowTimes", "questTracker", "questSetup", "questPreviewAhead", "questDanger", "questParty", "questPartySync", "questPartyGoal", "questPartyChat", "questPartyChatSteps", "questPartyHeartbeat", "questPartyTab", "questPartyShare", "questPartyCatchUp", "questPartyTogether", "questPartySurnames", "questPartyHelp",
                             "questFlightPlan", "questFlightToBoat", "questTravelHearth", "serviceFinder", "questFlightLearn", "questFlightGap", "questFlightListedWrong", "questFlightClientList", "questFlightOldSave", "questFlightDistant", "questFlightTalonbranch", "questFlyWords", "questFlightAcross", "questFlightZone", "navFlightLearnedLater", "navDruidFliers", "navNearestFlightMaster", "navFlyStepWaits", "navBoats", "navZeppelin", "navRoads", "navTram", "navNoTramHorde", "navSkyboatAndFerry", "navTimes", "navPasses", "navPassBack", "navTripPlan", "navPathFarAway", "questBoatNotNeeded", "questTeleportArrival", "questFlightHub", "questFlightBack", "questFlightMorbent", "questNearOtherMap", "questKodoRoundupAccept", "questFavorForKrazek", "questWinterSquid", "repGuides", "repKillBurst", "questTurninBurst", "questKillNoRecalc", "questTurninOnce", "questSlicedPlan", "holidayGuides", "firstMountGuide", "questStayInDesolace", "questTalrendisResume", "questBloodmageParts", "questOutleveledZonePass", "questFinishedChapter", "questStayInDesolaceLogin", "questLoginSameChapter", "questRouteMenu", "questPlaceRestore", "questPlaceLateLog", "questPlaceLateObjectives", "questPlaceLateSide", "questPlaceWaitEnds", "questPlaceWaitNext", "questPlaceLook", "questPlaceShifted", "questPlaceResync", "questArrowInsideZone", "questRoadPassed",
                             "questDarkshireStranglethornHandoff", "questDarkshirePantherSuggestion", "questDarkshireSouthshorePreview", "questDungeonChoice",
                             "questBossSteps", "questRaidGuides", "questRaidPrep", "dungeonFocusShare", "dungeonBossRoles", "questStockadeBossGuide", "questDungeonEncounterGuides",
                             "questEntrancePath", "questPathIndoors", "questEliteAsk", "questEliteInLog", "questEliteModes",
                             "questEliteChain", "questEliteFresh", "questSovikDungeon", "questSovikRoute", "questSovikWithoutRigWars",
                             "questIncendiariesDone", "questIncendiariesReady", "questAwbeePickup", "questFinklePickup",
                             "questHearthModernCooldown", "questFlightRouteInitialization", "questCompletedSet",
                             "questDungeonPreparation", "questDungeonIncompletePreparation", "questWetlandsRidgeLoop", "questWetlandsCarnageChoice", "questWetlandsCarnageSummon", "questPartyPolishedChat",
                             "questPartyAnnouncementPreview", "questPartyAnnouncementBudget", "questPartyProviderAnnounce",
                             "questZoneTripBack", "questZoneTripMoved", "questSkipBack", "questAwayGiver", "questAwayEscorts", "questRepLocked", "questLookBack", "questFailed",
                             "questErrandNext", "questCasingCheck", "questCasingNext", "questCasingMidway", "questLevelsBehind"):
                runs.append(("WARRIOR/full/quests-" + scenario, "WARRIOR", False, [scenario]))
            runs.append(("WARRIOR/full/walk-arrow", "WARRIOR", False, ["walk:0", "walkArrow"]))
            runs.append(("WARRIOR/full/walk-rim", "WARRIOR", False, ["walk:0", "walkRim"]))
            runs.append(("WARRIOR/full/walk-ahead", "WARRIOR", False, ["walk:1", "walkAhead"]))
            runs.append(("WARRIOR/full/walk-aside", "WARRIOR", False, ["walk:0", "walkAside"]))
            runs.append(("WARRIOR/full/walk-lift", "WARRIOR", False, ["walk:0", "walkLift"]))
            runs.append(("WARRIOR/full/walk-dry", "WARRIOR", False, ["walk:1", "walkDry"]))
            runs.append(("WARRIOR/full/walk-audit", "WARRIOR", False, ["walk:0", "walkAudit"]))
            runs.append(("WARRIOR/full/walk-corpse", "WARRIOR", False, ["walk:0", "walkCorpse"]))
            runs.append(("WARRIOR/full/walk-ground", "WARRIOR", False, ["walk:0", "walkGround"]))
            runs.append(("WARRIOR/full/walk-cave", "WARRIOR", False, ["walk:1", "walkCave"]))
            runs.append(("WARRIOR/full/walk-taken", "WARRIOR", False, ["walk:1", "walkTaken"]))
            runs.append(("WARRIOR/full/walk-plan", "WARRIOR", False, ["walk:0", "walkPlan"]))
            runs.append(("WARRIOR/minimal/walk-arrow", "WARRIOR", True, ["walk:0", "walkArrow"]))
            runs.append(("WARRIOR/full/blocked-report", "WARRIOR", False, ["blockedReport"]))
            runs.append(("WARRIOR/full/perf", "WARRIOR", False, ["perfRecorder", "edgeScanSliced", "questBagWalk"]))
            runs.append(("WARRIOR/minimal/perf", "WARRIOR", True, ["perfRecorder"]))
            for cls, scenario in (("HUNTER", "questHunterGuides"), ("SHAMAN", "questShamanGuides"),
                                  ("HUNTER", "questHordeHunter"), ("SHAMAN", "questHordeShaman"), ("MAGE", "questWarriorFangsOtherClass"), ("DRUID", "navDruidFliers"), ("DRUID", "questClassAlongDruid"), ("DRUID", "questClassAlongDruidNotTaken"), ("SHAMAN", "questClassAlongShaman"), ("SHAMAN", "questClassAlongShamanNotTaken")):
                runs.append((cls + "/full/quests-" + scenario, cls, False, [scenario]))
        for cls in CLASSES + [UNSUPPORTED]:
            runs.append(("%s/%s/main" % (cls, variant), cls, minimal, MAIN))
        for cls in CLASSES:
            runs.append(("%s/%s/icon" % (cls, variant), cls, minimal, ICON))
        runs.append(("WARRIOR/%s/warrior-macros" % variant, "WARRIOR", minimal, ["login", "warriorPackMacros"]))
        runs.append(("DRUID/%s/druid-macros" % variant, "DRUID", minimal, ["login", "druidMacros"]))
        runs.append(("WARRIOR/%s/talent-path-api" % variant, "WARRIOR", minimal, ["login", "talentPathApi"]))
        if minimal:
            runs.append(("WARRIOR/minimal/quest-announcement-preview", "WARRIOR", True, ["questPartyAnnouncementPreview"]))
        if not minimal:
            for cls in ("DRUID", UNSUPPORTED):
                runs.append(("%s/full/talent-path-api" % cls, cls, False, ["login", "talentPathApi"]))
            runs.append(("WARRIOR/full/talent-path-follow", "WARRIOR", False,
                         ["makeTalentWindow:name:PlayerSpellsFrame:all", "login", "talentPathFollow", "talentPathMismatch"]))
        runs.append(("WARRIOR/%s/talent-learn" % variant, "WARRIOR", minimal,
                     (["login"] if minimal else ["makeTalentWindow:name:PlayerSpellsFrame:all", "login"]) + ["talentLearn"]))
        runs.append(("MAGE/%s/talent-maxed-early" % variant, "MAGE", minimal,
                     (["login"] if minimal else ["makeTalentWindow:name:PlayerSpellsFrame:all", "login"]) + ["talentMaxedEarly"]))
        runs.append(("WARRIOR/%s/talent-path-trainer" % variant, "WARRIOR", minimal, ["login", "talentTrainerPath"]))
        runs.append(("WARRIOR/%s/talent-custom" % variant, "WARRIOR", minimal, ["login", "talentCustom"]))
        runs.append(("WARRIOR/%s/quest-icon-art" % variant, "WARRIOR", minimal, ["questIconArt"]))
        runs.append(("WARRIOR/%s/talent-code" % variant, "WARRIOR", minimal, ["login", "talentCode"]))
        if not minimal:
            runs.append(("WARRIOR/full/warrior-macros-upgrade", "WARRIOR", False, ["login", "warriorMacroUpgrade"]))
        runs.append(("WARRIOR/%s/persisted" % variant, "WARRIOR", minimal, PERSISTED))
        runs.append(("WARRIOR/%s/eui" % variant, "WARRIOR", minimal, EUI))
        runs.append(("WARRIOR/%s/eui-off" % variant, "WARRIOR", minimal, EUI_OFF))
        runs.append(("WARRIOR/%s/eui-late" % variant, "WARRIOR", minimal, EUI_LATE))
        if not minimal:
            runs.append(("PRIEST/full/eui", "PRIEST", False, EUI_OTHER_CLASS))
            for i, seq in enumerate(EUI_CARDS):
                runs.append(("WARRIOR/full/eui-cards-%d" % (i + 1), "WARRIOR", False, seq))
            runs.append(("WARRIOR/full/eui-early", "WARRIOR", False, EUI_EARLY))
            runs.append(("WARRIOR/full/eui-persisted", "WARRIOR", False, EUI_PERSISTED))
        runs.append(("MAGE/%s/persisted" % variant, "MAGE", minimal, PERSISTED))
        for cls in ("WARRIOR", "HUNTER", UNSUPPORTED):
            runs.append(("%s/%s/tracking" % (cls, variant), cls, minimal, TRACK))
        if not minimal:
            runs.append(("ROGUE/full/tracking-multi", "ROGUE", False, TRACK_MULTI))
            runs.append(("PRIEST/full/tracking-login-on", "PRIEST", False, TRACK_KICK))
            runs.append(("DRUID/full/tracking-learn", "DRUID", False, TRACK_LEARN))
        for cls in CLASSES:
            if not minimal:  # needs GetMacroInfo to recognise last session's macros
                runs.append(("%s/%s/lost-savedvars" % (cls, variant), cls, minimal, LOST_TALENTS))
        if not minimal:
            for cls in ("WARRIOR", "PRIEST", "DRUID"):
                runs.append(("%s/full/no-art" % cls, cls, False, NOART))
        runs.append(("WARRIOR/%s/prof" % variant, "WARRIOR", minimal, PROF))
        runs.append(("WARRIOR/%s/class-trainer" % variant, "WARRIOR", minimal, ["login", "classTrainer"]))
        runs.append(("WARRIOR/%s/trainer-known" % variant, "WARRIOR", minimal, ["login", "trainerKnown"]))
        for cls in ("DRUID", "PRIEST", "SHAMAN", "MAGE"):
            runs.append(("%s/%s/trainer-sources" % (cls, variant), cls, minimal, ["login", "trainerSources"]))
        runs.append(("WARRIOR/%s/prof-trainer" % variant, "WARRIOR", minimal, ["login", "profTrainer"]))
        runs.append(("WARRIOR/%s/vendor-junk" % variant, "WARRIOR", minimal, ["vendorJunk"]))
        runs.append(("WARRIOR/%s/vendor-repair" % variant, "WARRIOR", minimal, ["vendorRepair"]))
        runs.append(("WARRIOR/%s/vendor-shopping" % variant, "WARRIOR", minimal, ["vendorShopping"]))
        runs.append(("WARRIOR/%s/vendor-prof-supplies" % variant, "WARRIOR", minimal, ["vendorProfSupplies"]))
        runs.append(("WARRIOR/%s/mail-take-all" % variant, "WARRIOR", minimal, ["mailTakeAll"]))
        runs.append(("WARRIOR/%s/bag-sort" % variant, "WARRIOR", minimal, ["bagSort"]))
        runs.append(("WARRIOR/%s/addon-options" % variant, "WARRIOR", minimal, ["addonOptions"]))
        if not minimal:
            runs.append(("WARRIOR/full/vendor-shopping-quest", "WARRIOR", False, ["vendorShoppingQuest"]))
            runs.append(("WARRIOR/full/vendor-server", "WARRIOR", False, ["vendorServer"]))
            runs.append(("WARRIOR/full/vendor-pad", "WARRIOR", False, ["vendorPad"]))
            runs.append(("WARRIOR/full/vendor-buy-fails", "WARRIOR", False, ["vendorBuyFails"]))
            runs.append(("WARRIOR/full/vendor-late-window", "WARRIOR", False, ["vendorLateWindow"]))
            runs.append(("WARRIOR/full/mail-bags-full", "WARRIOR", False, ["mailBagsFull"]))
            runs.append(("WARRIOR/full/mail-auto-take", "WARRIOR", False, ["mailAutoTake"]))
            # WoW: Forever reads item info through C_Item.GetItemInfo only
            runs.append(("WARRIOR/full/c-item-junk", "WARRIOR", False, ["noGlobalItemInfo", "vendorJunk"]))
            runs.append(("WARRIOR/full/c-item-reward", "WARRIOR", False, ["noGlobalItemInfo", "questReward"]))
            runs.append(("WARRIOR/full/c-item-enchant", "WARRIOR", False, ["noGlobalItemInfo"] + ENCHANT))
        runs.append(("WARRIOR/%s/stats-counters" % variant, "WARRIOR", minimal, ["statsCounters"]))
        runs.append(("WARRIOR/%s/stats-level-up" % variant, "WARRIOR", minimal, ["statsLevelUp"]))
        runs.append(("WARRIOR/%s/pace-kills" % variant, "WARRIOR", minimal, ["paceKills"]))
        runs.append(("WARRIOR/%s/pace-kills-locale" % variant, "WARRIOR", minimal, ["paceKillsLocale"]))
        runs.append(("WARRIOR/%s/pace-kills-grammar" % variant, "WARRIOR", minimal, ["paceKillsGrammar"]))
        runs.append(("WARRIOR/%s/pace-kills-number-first" % variant, "WARRIOR", minimal, ["paceKillsNumberFirst"]))
        runs.append(("WARRIOR/%s/stats-from-pct" % variant, "WARRIOR", minimal, ["statsFromPct"]))
        if minimal:
            runs.append(("WARRIOR/minimal/minimap-pins", "WARRIOR", True, ["minimapPins"]))
            runs.append(("WARRIOR/minimal/quests-setup", "WARRIOR", True, ["questSetup"]))
            runs.append(("WARRIOR/minimal/guide-rows", "WARRIOR", True, ["guideRowsLong"]))
            runs.append(("WARRIOR/minimal/step-xp", "WARRIOR", True, ["stepXP"]))
            runs.append(("WARRIOR/minimal/portrait", "WARRIOR", True, ["questPortrait"]))
            runs.append(("WARRIOR/minimal/step-buttons", "WARRIOR", True, ["stepButtons"]))
            runs.append(("WARRIOR/minimal/elite-fresh", "WARRIOR", True, ["questEliteFresh"]))
        runs.append(("WARRIOR/%s/stats-tab" % variant, "WARRIOR", minimal, ["statsTab", "tabRowFits"]))
        runs.append(("WARRIOR/%s/gold-mount" % variant, "WARRIOR", minimal, ["goldMountFund"]))
        runs.append(("WARRIOR/%s/auction" % variant, "WARRIOR", minimal, ["auctionTools"]))
        runs.append(("WARRIOR/%s/auction-pad" % variant, "WARRIOR", minimal, ["auctionPad", "auctionPadCycleClose"]))
        runs.append(("WARRIOR/%s/auction-cover" % variant, "WARRIOR", minimal, ["auctionCoverBlizzard"]))
        if not minimal:
            runs.append(("WARRIOR/full/auctionator", "WARRIOR", False, ["auctionAuctionator"]))
        runs.append(("WARRIOR/%s/auction-trade" % variant, "WARRIOR", minimal, ["auctionTrade"]))
        runs.append(("WARRIOR/%s/auction-shopping" % variant, "WARRIOR", minimal, ["skills:AL;10;75:professions", "auctionShopping"]))
        runs.append(("WARRIOR/%s/characters" % variant, "WARRIOR", minimal, ["charactersPage"]))
        runs.append(("WARRIOR/%s/belongings" % variant, "WARRIOR", minimal, ["belongings"]))
        runs.append(("WARRIOR/%s/auction-upgrades" % variant, "WARRIOR", minimal, ["auctionUpgrades"]))
        runs.append(("WARRIOR/%s/auction-craft-worth" % variant, "WARRIOR", minimal, ["skills:AL;10;75:professions", "auctionCraftWorth"]))
        runs.append(("WARRIOR/%s/auction-farms" % variant, "WARRIOR", minimal, ["auctionFarms"]))
        runs.append(("WARRIOR/%s/farm-guide" % variant, "WARRIOR", minimal, ["farmGuide"]))
        runs.append(("WARRIOR/%s/farm-way-kept" % variant, "WARRIOR", minimal, ["farmWayKept"]))
        runs.append(("WARRIOR/%s/farm-runs" % variant, "WARRIOR", minimal, ["farmRuns"]))
        runs.append(("WARRIOR/%s/farm-zones" % variant, "WARRIOR", minimal, ["farmZones"]))
        runs.append(("SHAMAN/%s/farm-zones" % variant, "SHAMAN", minimal, ["farmZones"]))
        if not minimal:
            runs.append(("WARRIOR/full/auction-relist", "WARRIOR", False, ["auctionRelist"]))
        if not minimal:
            runs.append(("WARRIOR/full/c-item-count", "WARRIOR", False, ["noGlobalItemCount", "skills:AL;10;75:professions", "auctionShopping"]))
            runs.append(("WARRIOR/full/c-item-count-prof", "WARRIOR", False, ["noGlobalItemCount", "skills:HE;1;75,AL;1;75:professions:Alliance:Human", "login", "profRecipesToBuy"]))
            runs.append(("WARRIOR/full/auction-quick-sell", "WARRIOR", False, ["auctionQuickSell"]))
            runs.append(("WARRIOR/full/auction-quick-sell-kept", "WARRIOR", False, ["auctionQuickSellKept"]))
            runs.append(("WARRIOR/full/auction-quick-sell-reagent", "WARRIOR", False, ["auctionQuickSellReagentBag"]))
            runs.append(("WARRIOR/full/auction-live-off", "WARRIOR", False, ["auctionLiveOff"]))
            runs.append(("WARRIOR/full/auction-snipe-guard", "WARRIOR", False, ["auctionSnipeGuard"]))
            runs.append(("WARRIOR/full/vendor-snipe-card", "WARRIOR", False, ["vendorSnipeCard"]))
            runs.append(("WARRIOR/full/vendor-snipe-keeps", "WARRIOR", False, ["vendorSnipeKeeps"]))
            runs.append(("WARRIOR/full/auction-share-catchup", "WARRIOR", False, ["auctionShareCatchup"]))
        if not minimal:
            runs.append(("WARRIOR/full/auction-big-scan", "WARRIOR", False, ["auctionBigScan"]))
            runs.append(("WARRIOR/full/auction-market", "WARRIOR", False, ["auctionMarket"]))
        runs.append(("WARRIOR/%s/auction-share" % variant, "WARRIOR", minimal, ["auctionShare"]))
        runs.append(("WARRIOR/%s/auction-warm" % variant, "WARRIOR", minimal, ["auctionWarm"]))
        runs.append(("WARRIOR/%s/auction-compact" % variant, "WARRIOR", minimal, ["auctionCompact"]))
        runs.append(("WARRIOR/%s/auction-per-char" % variant, "WARRIOR", minimal, ["auctionPerChar"]))
        runs.append(("WARRIOR/%s/journey-record" % variant, "WARRIOR", minimal, ["journeyRecord"]))
        runs.append(("WARRIOR/%s/journey-tab" % variant, "WARRIOR", minimal, ["journeyTab"]))
        runs.append(("WARRIOR/%s/addon-tab-api" % variant, "WARRIOR", minimal, ["addonTabApi"]))
        runs.append(("WARRIOR/%s/journey-api" % variant, "WARRIOR", minimal, ["journeyApi"]))
        runs.append(("WARRIOR/%s/journey-deeds" % variant, "WARRIOR", minimal, ["journeyDeeds"]))
        runs.append(("WARRIOR/%s/journey-tales" % variant, "WARRIOR", minimal, ["journeyTales"]))
        runs.append(("WARRIOR/%s/journey-camp" % variant, "WARRIOR", minimal, ["journeyCamp"]))
        runs.append(("WARRIOR/%s/journey-lore" % variant, "WARRIOR", minimal, ["journeyLore"]))
        runs.append(("WARRIOR/%s/journey-wilds" % variant, "WARRIOR", minimal, ["journeyWilds"]))
        runs.append(("WARRIOR/%s/journey-voice" % variant, "WARRIOR", minimal, ["journeyVoice"]))
        runs.append(("WARRIOR/%s/journey-prose" % variant, "WARRIOR", minimal, ["journeyProse"]))
        runs.append(("WARRIOR/%s/journey-companions" % variant, "WARRIOR", minimal, ["journeyCompanions"]))
        runs.append(("WARRIOR/%s/journey-social" % variant, "WARRIOR", minimal, ["journeySocial"]))
        runs.append(("WARRIOR/%s/journey-guard" % variant, "WARRIOR", minimal, ["journeyGuard"]))
        runs.append(("WARRIOR/%s/journey-dungeons" % variant, "WARRIOR", minimal, ["journeyDungeons"]))
        runs.append(("WARRIOR/%s/journey-party" % variant, "WARRIOR", minimal, ["journeyParty"]))
        runs.append(("WARRIOR/%s/journey-explore" % variant, "WARRIOR", minimal, ["journeyExplore"]))
        runs.append(("WARRIOR/%s/journey-holidays" % variant, "WARRIOR", minimal, ["journeyHolidays"]))
        runs.append(("WARRIOR/%s/journey-roadside" % variant, "WARRIOR", minimal, ["journeyRoadside"]))
        runs.append(("WARRIOR/%s/journey-battles" % variant, "WARRIOR", minimal, ["journeyBattles"]))
        runs.append(("WARRIOR/%s/journey-arms" % variant, "WARRIOR", minimal, ["journeyArms"]))
        runs.append(("WARRIOR/%s/journey-verse" % variant, "WARRIOR", minimal, ["journeyVerse"]))
        runs.append(("WARRIOR/%s/journey-overview" % variant, "WARRIOR", minimal, ["journeyOverview"]))
        runs.append(("WARRIOR/%s/journey-mirth" % variant, "WARRIOR", minimal, ["journeyMirth"]))
        runs.append(("WARRIOR/%s/journey-honours" % variant, "WARRIOR", minimal, ["journeyHonours"]))
        runs.append(("WARRIOR/%s/journey-tome" % variant, "WARRIOR", minimal, ["journeyTome"]))
        runs.append(("WARRIOR/%s/journey-trials" % variant, "WARRIOR", minimal, ["journeyTrials"]))
        runs.append(("WARRIOR/%s/journey-bestiary" % variant, "WARRIOR", minimal, ["journeyBestiary"]))
        runs.append(("WARRIOR/%s/journey-fables" % variant, "WARRIOR", minimal, ["journeyFables"]))
        runs.append(("WARRIOR/%s/journey-wonders" % variant, "WARRIOR", minimal, ["journeyWonders"]))
        runs.append(("WARRIOR/%s/window-height" % variant, "WARRIOR", minimal, ["windowHeight"]))
        runs.append(("WARRIOR/%s/window-width" % variant, "WARRIOR", minimal, ["windowWidth"]))
        runs.append(("WARRIOR/%s/special-guide-lists" % variant, "WARRIOR", minimal, ["specialGuideLists"]))
        runs.append(("WARRIOR/%s/talent-presets" % variant, "WARRIOR", minimal, ["talentPresets"]))
        if not minimal:
            runs.append(("WARRIOR/full/journey-thin", "WARRIOR", False, ["journeyThin"]))
            runs.append(("WARRIOR/full/journey-story-pages", "WARRIOR", False, ["journeyStoryPages"]))
            runs.append(("WARRIOR/full/journey-recap", "WARRIOR", False, ["journeyRecap"]))
            runs.append(("WARRIOR/full/journey-quest-lines", "WARRIOR", False, ["journeyQuestLines"]))
            runs.append(("WARRIOR/full/journey-chronicle", "WARRIOR", False, ["journeyChronicle"]))
        if not minimal:
            runs.append(("WARRIOR/full/stats-lost", "WARRIOR", False, LOST + ["statsTabLost"]))
        runs.append(("WARRIOR/%s/pace" % variant, "WARRIOR", minimal, ["paceCard"]))
        if not minimal:
            runs.append(("WARRIOR/full/pace-lost", "WARRIOR", False, LOST + ["paceCardLost"]))
        runs.append(("PALADIN/%s/prof-skilllines" % variant, "PALADIN", minimal, PROF_LINES))
        runs.append(("PALADIN/%s/prof-closed-heading" % variant, "PALADIN", minimal, PROF_CLOSED))
        runs.append(("MAGE/%s/prof-none" % variant, "MAGE", minimal, PROF_NONE))
        runs.append(("WARRIOR/%s/prof-learned-switch" % variant, "WARRIOR", minimal, ["login", "profLearnedSwitch"]))
        runs.append(("WARRIOR/%s/prof-shop-scope" % variant, "WARRIOR", minimal,
                     ["skills:BS;97;150,MI;140;225:professions", "login", "profShopScope"]))
        runs.append(("WARRIOR/%s/prof-route-overview" % variant, "WARRIOR", minimal,
                     ["skills:AL;1;75,TA;20;75:professions", "login", "profRouteOverview"]))
        runs.append(("WARRIOR/%s/prof-browse" % variant, "WARRIOR", minimal,
                     ["skills:BS;97;150,MI;140;225:professions", "login", "profBrowse"]))
        runs.append(("WARRIOR/%s/prof-reader" % variant, "WARRIOR", minimal, ["login", "profReaderRecovery"]))
        runs.append(("WARRIOR/%s/prof-reader-open" % variant, "WARRIOR", minimal, ["login", "profReaderRecoversAfterOpen"]))
        runs.append(("WARRIOR/%s/prof-reader-closed-weapons" % variant, "WARRIOR", minimal,
                     ["skills:MI;30;75:skilllines", "login", "profOpenHeadingWithClosedWeapons"]))
        runs.append(("WARRIOR/%s/prof-herbalism" % variant, "WARRIOR", minimal, HERBALISM + ["herbalismTab"]))
        runs.append(("WARRIOR/%s/prof-herbalism-cards" % variant, "WARRIOR", minimal, HERBALISM + ["herbalismCards"]))
        skills_api = "skilllines" if minimal else "professions"
        runs.append(("WARRIOR/%s/prof-skinning-leatherworking" % variant, "WARRIOR", minimal,
                     ["skills:SK;1;75,LW;1;75:%s:Alliance:Human" % skills_api, "login", "skinningLeatherworkingTab"]))
        runs.append(("WARRIOR/%s/prof-alchemy" % variant, "WARRIOR", minimal,
                     ["skills:HE;1;75,AL;1;75:%s:Alliance:Human" % skills_api, "login", "alchemyTab"]))
        runs.append(("WARRIOR/%s/prof-recipes" % variant, "WARRIOR", minimal,
                     ["skills:HE;1;75,AL;1;75:%s:Alliance:Human" % skills_api, "login", "profRecipesToBuy"]))
        runs.append(("WARRIOR/%s/prof-engineering" % variant, "WARRIOR", minimal,
                     ["skills:MI;1;75,EG;1;75:%s:Alliance:Gnome" % skills_api, "login", "engineeringTab"]))
        runs.append(("WARRIOR/%s/prof-audit" % variant, "WARRIOR", minimal,
                     ["skills:EG;16;90,MI;1;75,BS;1;75:%s:Alliance:Gnome" % skills_api, "login", "profAudit"]))
        runs.append(("WARRIOR/%s/prof-first-aid" % variant, "WARRIOR", minimal,
                     ["skills:MI;1;75,EG;1;75,FA;1;75:%s:Alliance:Human" % skills_api, "login", "firstAidTab"]))
        runs.append(("WARRIOR/%s/prof-cooking" % variant, "WARRIOR", minimal,
                     ["skills:MI;1;75,CO;1;75:%s:Alliance:Human" % skills_api, "login", "cookingTab"]))
        side, race = ("Horde", "Orc") if minimal else ("Alliance", "Human")
        runs.append(("WARRIOR/%s/prof-fishing" % variant, "WARRIOR", minimal,
                     ["skills:MI;1;75,EG;1;75,CO;1;75,FA;1;75,FI;1;75:%s:%s:%s" % (skills_api, side, race),
                      "login", "fishingTab"]))
        if not minimal:
            runs.append(("WARRIOR/full/craft-leatherworking", "WARRIOR", False,
                         ["skills:SK;20;75,LW;235;300:professions", "makeCraftWindow", "login", "craftLeatherworking"]))
            runs.append(("WARRIOR/full/craft-alchemy", "WARRIOR", False,
                         ["skills:AL;265;300:professions", "makeCraftWindow", "login", "craftAlchemy"]))
            runs.append(("WARRIOR/full/craft-profit", "WARRIOR", False,
                         ["skills:AL;205;300:professions", "makeCraftWindow", "login", "craftProfit"]))
            runs.append(("WARRIOR/full/craft-overview", "WARRIOR", False,
                         ["skills:CO;300;300:professions", "makeCraftWindow:retail", "login", "craftOverviewPage"]))
            runs.append(("WARRIOR/full/craft-engineering", "WARRIOR", False,
                         ["skills:EG;285;300:professions", "makeCraftWindow", "login", "craftEngineering"]))
            runs.append(("WARRIOR/full/craft-first-aid", "WARRIOR", False,
                         ["skills:FA;180;225:professions", "makeCraftWindow", "login", "craftFirstAid"]))
            runs.append(("WARRIOR/full/craft-first-aid-cap", "WARRIOR", False,
                         ["skills:FA;150;150:professions:Alliance:Human", "makeCraftWindow", "login", "craftFirstAidCap"]))
            runs.append(("WARRIOR/full/craft-first-aid-cap-horde", "WARRIOR", False,
                         ["skills:FA;150;150:professions:Horde:Orc", "makeCraftWindow", "login", "craftFirstAidCap"]))
        runs.append(("WARRIOR/%s/tailor" % variant, "WARRIOR", minimal, TAILOR))
        runs.append(("MAGE/%s/tailor-only" % variant, "MAGE", minimal, TAILOR_ONLY))
        runs.append(("PALADIN/%s/tailor-skilllines" % variant, "PALADIN", minimal, TAILOR_LINES))
        runs.append(("PALADIN/%s/tailor-closed-heading" % variant, "PALADIN", minimal, TAILOR_CLOSED))
        runs.append(("WARRIOR/%s/enchant" % variant, "WARRIOR", minimal, ENCHANT))
        runs.append(("PRIEST/%s/enchant-skilllines" % variant, "PRIEST", minimal, ENCHANT_LINES))
        for cls in ("WARRIOR", "HUNTER"):
            runs.append(("%s/%s/prof-skillups" % (cls, variant), cls, minimal, PROF_UPS))
        for cls in ("WARRIOR", "MAGE"):
            runs.append(("%s/%s/pad" % (cls, variant), cls, minimal, PAD))
        runs.append(("WARRIOR/%s/banner-target" % variant, "WARRIOR", minimal, PROF_BANNER))
        for shortcut in ("slash", "click"):
            runs.append(("WARRIOR/%s/banner-target-%s" % (variant, shortcut), "WARRIOR", minimal,
                         ["login", "profRemovedBanner:" + shortcut]))
        runs.append(("WARRIOR/%s/craft" % variant, "WARRIOR", minimal, CRAFT))
        if not minimal:
            runs.append(("PRIEST/full/craft", "PRIEST", False, CRAFT))
            runs.append(("WARRIOR/full/craft-retail", "WARRIOR", False, CRAFT_RETAIL))
            runs.append(("WARRIOR/full/craft-scrollbox", "WARRIOR", False, CRAFT_SCROLLBOX))
            for mode in ("classic", "retail"):
                runs.append(("WARRIOR/full/craft-gathering-" + mode, "WARRIOR", False,
                             ["makeCraftWindow:" + mode, "login", "craftGathering"]))
            runs.append(("WARRIOR/full/craft-profession-book", "WARRIOR", False,
                         ["login", "craftProfessionBook"]))

    known = {r[0]: r for r in runs}
    for code, wanted in LOCALE_RUNS.items():
        for name in wanted:
            _, cls, minimal, steps = known[name]
            runs.append(("%s-%s" % (name, code), cls, minimal, ["locale:" + code] + list(steps)))
    runs = [r for r in runs if not only or only in r[0]]
    jobs = [(name, cls, minimal, files, steps) for name, cls, minimal, steps in runs]
    with multiprocessing.Pool(min(len(jobs), os.cpu_count() or 4) or 1) as pool:
        results = pool.starmap(run_sequence, jobs)
    for (name, _, _, _), (failures, probs) in zip(runs, results):
        uniq = sorted(set(probs))
        status = "ok" if not failures and not uniq else "FAIL"
        print("%-4s %s" % (status, name))
        for f in failures:
            print("     " + f.replace("\n", "\n     "))
        for p in uniq[:15]:
            print("     problem: " + p)
        if len(uniq) > 15:
            print("     ... and %d more problems" % (len(uniq) - 15))
        if status != "ok":
            failed.append(name)

    if warnings:
        print("\n%d data warning(s) (not failures):" % len(warnings))
        for w in (warnings if verbose else warnings[:12]):
            print("  warn", w)
        if not verbose and len(warnings) > 12:
            print("  ... run with -v for all")
    print("\n%s: %d run(s) failed, %.1fs" % ("FAILED" if failed else "PASSED", len(failed), time.time() - t0))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
