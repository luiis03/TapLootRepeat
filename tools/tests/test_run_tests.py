import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import run_tests  # noqa: E402


class ScriptErrorsTest(unittest.TestCase):
    def test_detects_parse_errors_gut_would_skip(self):
        out = ("SCRIPT ERROR: Parse Error: Could not find type \"Balance\"\n"
               "   at: GDScript::reload (res://tests/unit/test_balance.gd:3)\n"
               "Passing Tests        21\n")
        self.assertEqual(len(run_tests.script_errors(out)), 1)

    def test_clean_output(self):
        self.assertEqual(run_tests.script_errors("Passing Tests 29\nAll tests passed!\n"), [])


if __name__ == "__main__":
    unittest.main()
