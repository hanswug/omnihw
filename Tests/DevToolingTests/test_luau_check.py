import importlib.util
from pathlib import Path
import sys
import tempfile
import unittest


SCRIPTS = Path(__file__).resolve().parents[2] / "Scripts"
SPEC = importlib.util.spec_from_file_location("luau_check", SCRIPTS / "luau_check.py")
gate = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(gate)

STUB = """
import sys
from pathlib import Path
flagged = {flagged!r}
failed = False
for name in sys.argv[2:]:
    path = Path(name)
    if path.name in flagged:
        print(f"{{name}}:{{len(path.read_text().splitlines())}}:1: TypeError: {{flagged[path.name]}}")
        failed = True
sys.exit(1 if failed else 0)
"""


class LuauCheckGateTests(unittest.TestCase):
    def setUp(self):
        raw = tempfile.TemporaryDirectory()
        self.addCleanup(raw.cleanup)
        self.root = Path(raw.name)
        self.recipes = ["local a = 1\n", "local b = 2\n"]
        self.clean = {"ok.luau": "--!strict\nlocal x = 1\n"}
        self.rejected = {"typo.luau": "--!strict\nlocal wm = omniwm\nwm.cmd.focuss()\n"}
        self.rejections = {"typo.luau": "Key 'focuss' not found"}
        for folder, files in (("clean", self.clean), ("rejected", self.rejected)):
            (self.root / folder).mkdir()
            for name, text in files.items():
                (self.root / folder / name).write_text(text)
        self.recipe_folder = self.root / "recipes"
        self.recipe_folder.mkdir()
        for index, recipe in enumerate(self.recipes, 1):
            (self.recipe_folder / f"recipe-{index}.luau").write_text(recipe)

    def stub(self, flagged):
        path = self.root / "stub.py"
        path.write_text(STUB.format(flagged=flagged))
        return [sys.executable, str(path)]

    def test_a_checker_that_rejects_exactly_the_mistakes_passes(self):
        clean, rejected, problems = gate.check(self.stub(self.rejections), self.recipe_folder, self.root, self.rejections)
        self.assertEqual(problems, [])
        self.assertEqual(clean, len(self.clean) + len(self.recipes))
        self.assertEqual(rejected, len(self.rejected))

    def test_a_mistake_the_checker_accepts_is_reported(self):
        _, _, problems = gate.check(self.stub({}), self.recipe_folder, self.root, self.rejections)
        self.assertEqual(len(problems), len(self.rejected))
        self.assertIn(next(iter(self.rejected)), problems[0])

    def test_a_diagnostic_in_a_clean_file_is_reported(self):
        flagged = dict(self.rejections, **{next(iter(self.clean)): "unexpected"})
        _, _, problems = gate.check(self.stub(flagged), self.recipe_folder, self.root, self.rejections)
        self.assertEqual(len(problems), 1)
        self.assertIn("clean files reported diagnostics", problems[0])

    def test_output_on_stderr_from_a_clean_run_is_reported(self):
        command = self.stub(self.rejections)
        noisy = self.root / "noisy.py"
        noisy.write_text("import runpy, sys\nprint('note', file=sys.stderr)\nsys.argv = sys.argv[1:]\nrunpy.run_path(sys.argv[0], run_name='__main__')\n")
        _, _, problems = gate.check([sys.executable, str(noisy), command[1]], self.recipe_folder, self.root, self.rejections)
        self.assertTrue(any("clean files reported diagnostics" in problem for problem in problems))

    def test_a_missing_expectation_for_a_fixture_is_reported(self):
        _, _, problems = gate.check(self.stub(self.rejections), self.recipe_folder, self.root, {})
        self.assertTrue(any("differ from" in problem for problem in problems))


if __name__ == "__main__":
    unittest.main()
