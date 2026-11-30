"""Exercise the files exactly as installed, with a separate namespace per WoW addon."""
from pathlib import Path
import sys
import tempfile
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
from modules import CORE, FEATURES, layout, write_files
from run import new_state


class NativeModules(unittest.TestCase):
    def test_load_combinations(self):
        files = layout(b"test")
        for asset in ("paper", "leather", "ornament", "corner"):
            self.assertIn(f"{CORE}/media/journey-{asset}.tga", files)
        docs = (Path(__file__).resolve().parents[1] / "GUIDE_PACK_API.md").read_text(encoding="utf-8-sig")
        example = docs.split("```lua\n", 1)[1].split("\n```", 1)[0]
        example += '\nassert(ok, reason)'
        cases = [(), tuple(sorted(FEATURES)), tuple(reversed(FEATURES))]
        cases += [(feature,) for feature in FEATURES]
        cases += [tuple(other for other in sorted(FEATURES) if other != feature) for feature in FEATURES]
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            write_files(root, files)
            for selected in cases:
                with self.subTest(selected=selected):
                    paths = []
                    for name in (CORE, *(f"{CORE}_{key}" for key in selected)):
                        toc = files[f"{name}/{name}.toc"].decode()
                        paths.extend(str(root / name / line) for line in toc.splitlines() if line and not line.startswith("#"))
                    lua, error = new_state("WARRIOR", False, paths)
                    self.assertIsNone(error)
                    lua.execute(example.encode())
                    lua.execute(b"MOCK.event('ADDON_LOADED', 'LevelingCodex')")
                    for feature in FEATURES:
                        actual = lua.eval(b"MOCK.ns.moduleAvailable")(feature.encode())
                        self.assertEqual(actual, feature in selected, feature)
                    failure = lua.eval(b"MOCK.try")(lua.eval(b"function() SCENARIOS.nativeModules() end"))
                    self.assertIsNone(failure, failure.decode() if failure else "")
                    problems = lua.eval(b"MOCK.problems")
                    self.assertEqual(len(problems), 0, list(problems.values()))


if __name__ == "__main__":
    unittest.main()
