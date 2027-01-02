"""Build the file layout WoW and the CurseForge packager consume."""
from pathlib import Path
import argparse
import re

ROOT = Path(__file__).resolve().parents[1]
CORE = "LevelingCodex"
TOKEN = b"@project-version@"

FEATURES = {
    "Leveling": ("Talent Codex", """
        Data TalentTreeData TalentPaths PathMacros MacroItemData Guide Talents Macros TalentTab TalentGuide
    """),
    "QuestGuide": ("Quest Codex", """
        QuestData QuestAlternateData QuestData3040 QuestData4050 QuestData5060 QuestDungeonData QuestDungeonData3060
        QuestSpecialData QuestHordeData QuestHordeMulgore QuestHordeTirisfal QuestHordeSkyborne QuestHordeBarrens
        QuestHorde22to30 QuestHorde3040 QuestHorde4050 QuestHorde5060 QuestHordeRiverglades QuestAuditRoutes
        QuestHyjalData QuestHordeDungeons QuestHordeDungeons3045 QuestHordeDungeons4560 QuestForeverDungeons QuestRaidData
        QuestHordeClassWarriorPaladin QuestHordeClassHunterRogue QuestHordeClassCasters QuestHordeClassDruidShaman
        QuestHordeClass3060 QuestRepData QuestHolidayData DungeonEncounters DungeonRoles QuestExtras QuestWhereData QuestClassData QuestMobData QuestNPCData QuestShopData QuestDangerData QuestServiceData
        Quests QuestSupport QuestRoads QuestTravel QuestGuide QuestMap QuestPortrait QuestParty ServiceFinder QuestRouteMenu QuestTab
    """),
    "Paths": ("Path Codex", "WalkData0 WalkData1 WalkData2991 Walk"),
    "Prep": ("Endgame Codex", "PrepGear PrepDungeon MaxLevelPrep"),
    "Loot": ("Loot Codex", "LootData Loot LootProfiles LootItems LootCompare LootCatalog LootTargets LootTab LootMap LootHints LootTracker LootEquip LootBest ItemBookData ItemBook"),
    "Professions": ("Profession Codex", "ProfessionData ProfessionPlaces Professions Disenchant ProfessionTab ProfessionGuide"),
    "Journey": ("Journey Codex", """
        Journey JourneyBook JourneyDeeds JourneyTales JourneyQuestLog JourneyLore JourneyVoice JourneyStory
        JourneyWilds JourneyCompanions JourneySocial JourneySocialPage JourneyQuestLines
        JourneyDungeons JourneyParty JourneyOverview JourneyMirth JourneyHonours JourneyExplore JourneyHolidays JourneyRoadside JourneyBattles JourneyArmoury JourneyLedger JourneyVerse JourneyMoments JourneyChronicle JourneyAlmanac JourneyTome JourneyTrials JourneyBestiary JourneyFables JourneyWonders JourneyAPI
    """),
    "Stats": ("Stats Codex", "Pace Stats Gold Characters Belongings"),
    "Auction": ("Auction Codex", "Auction AuctionTrade AuctionMarket AuctionShare RecipeData AuctionShop CraftProfit AuctionWorth AuctionCraft GoldFarmData GoldFarmSpots AuctionFarms FarmGuide AuctionUpgrades AuctionPanel"),
    "Utilities": ("Helper Codex", "Tracking Vendor Mailbox BagSort"),
}
SHARED = set("NameData Theme Names Perf ArtAtlas Art SkinSupport QuestClient GuidePacks QuestFlightData Banner Window AddonAPI Gamepad GamepadNative Minimap TrainerGuide Options Init".split())
# What each feature folder's notes say in the AddOns list (ASCII).
NOTES = {
    "Leveling": "Talent paths, macros and trainer visits for every class, 10-60.",
    "QuestGuide": "Alliance and Horde 1-60 quest route: step window, arrow, map pins, party sync.",
    "Paths": "The walking map: the arrow and the map lines lead round mountains, through doors and caves.",
    "Prep": "Getting ready for level 60: dungeon sets, prep quests and dungeon runs.",
    "Loot": "Gear upgrades, drop tables, where to find them, and the Item Book: every usable item, searchable by effect.",
    "Professions": "Profession guides 1-300, the crafting window and trainer cards.",
    "Journey": "A storybook of your adventure in Azeroth.",
    "Stats": "Your leveling pace, level splits, gold, all your characters and which of them has an item.",
    "Auction": "Auction house prices, deals, the sniper, gear upgrades, quick selling and a crafting shopping list.",
    "Utilities": "Sells junk, repairs, takes your mail, cleans up your bags and keeps gathering tracking on.",
}
ASSETS = {
    None: ("journey-paper.tga", "journey-leather.tga", "journey-ornament.tga", "journey-corner.tga",
           "kit-forever.tga", "kit-codex.tga", "hide.tga", "vellum.tga", "plates.tga", "lands.tga", "scenes.tga",
           "tales.tga", "deeds.tga", "foes.tga", "sagas.tga", "wonders.tga", "marvels.tga", "halls.tga", "thumbs.tga", "beasts.tga", "crests.tga", "letters.tga", "borders.tga", "codex-head.ttf", "codex-title.ttf"),
    "QuestGuide": ("quest-arrow.tga",),
    "Auction": ("loot-ornament.tga",),
    "Loot": ("loot-paper.tga", "loot-stage.tga", "loot-ornament.tga", "loot-ribbon.tga"),
}
NAMESPACE = re.compile(rb"^local _,\s*ns = \.\.\.[ \t]*\r?$", re.MULTILINE)


def source_lists():
    """The source TOC preserves the legacy regression harness's full load order."""
    lines = (ROOT / (CORE + ".toc")).read_text(encoding="utf-8").splitlines()
    assigned = {}
    for feature, (_, names) in FEATURES.items():
        for name in names.split():
            if name in assigned or name in SHARED:
                raise ValueError(f"duplicate assignment for {name}.lua")
            assigned[name] = feature
    order = {key: [] for key in (None, *FEATURES)}
    for line in lines:
        if not line or line.startswith("#"):
            continue
        name = Path(line).stem
        order[None if name in SHARED else assigned.pop(name)].append(line)
    if assigned:
        raise ValueError(f"modules include files missing from the source TOC: {assigned}")
    return [line for line in lines if line.startswith("##")], order


def layout(version=TOKEN):
    """Map each installed path to its packaged bytes."""
    metadata, order = source_lists()
    files = {}
    for key, names in order.items():
        addon = CORE if key is None else f"{CORE}_{key}"
        if key is None:
            header = [
                "## Title: Leveling Codex" if line.startswith("## Title:") else
                "## Notes: The Codex window, settings and minimap button, needed by every Codex module. /codex" if line.startswith("## Notes:") else
                line
                for line in metadata
            ]
            files[f"{addon}/Bindings.xml"] = (ROOT / "Bindings.xml").read_bytes()
        else:
            header = [
                next(line for line in metadata if line.startswith("## Interface:")),
                f"## Title: {FEATURES[key][0]}",
                f"## Notes: {NOTES[key]} Part of the Leveling Codex.",
                "## Author: The Leveling Codex",
                "## Version: @project-version@",
                f"## Dependencies: {CORE}",
                "## IconTexture: Interface\\Icons\\Achievement_Level_60",
            ]
        body = ("\n".join([*header, "", *names]) + "\n").encode("utf-8").replace(TOKEN, version)
        files[f"{addon}/{addon}.toc"] = body
        files[f"{addon}/{addon}_Camelot.toc"] = body
        for name in names:
            data = (ROOT / name).read_bytes()
            if key is not None:
                data = NAMESPACE.sub(b"local ns = LevelingCodexCore", data, count=1)
                if key in ASSETS:
                    separator = chr(92) * 2  # Lua source uses an escaped backslash.
                    old = separator.join((CORE, "media", "")).encode("ascii")
                    new = separator.join((addon, "media", "")).encode("ascii")
                    data = data.replace(old, new)
            files[f"{addon}/{name}"] = data
        for name in ASSETS.get(key, ()):
            files[f"{addon}/media/{name}"] = (ROOT / "media" / name).read_bytes()
    return files


def write_files(target, files):
    for relative, data in files.items():
        path = target / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data)
        if path.read_bytes() != data:
            raise OSError(f"copy verification failed: {path}")


def stage_release(target):
    # Run in the disposable release checkout. BigWigs moves the nested addon
    # folders beside the core and performs its normal version substitution.
    files = layout()
    _, order = source_lists()
    prepared = {}
    for path, data in files.items():
        addon, name = path.split("/", 1)
        prepared[name if addon == CORE else f"Modules/{path}"] = data
    write_files(target, prepared)
    pkgmeta = target / ".pkgmeta"
    with pkgmeta.open("a", encoding="utf-8") as out:
        for key in FEATURES:
            for path in order[key]:
                out.write(f"  - {path}\n")
            for asset in ASSETS.get(key, ()):
                out.write(f"  - media/{asset}\n")
        out.write("\nmove-folders:\n")
        for key in FEATURES:
            name = f"{CORE}_{key}"
            out.write(f"  {CORE}/Modules/{name}: {name}\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stage-release", type=Path, required=True, help="disposable packager checkout")
    args = parser.parse_args()
    stage_release(args.stage_release.resolve())
