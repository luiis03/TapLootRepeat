import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import csv_to_json  # noqa: E402


class ConvertCellTest(unittest.TestCase):
    def test_types(self):
        self.assertIsNone(csv_to_json.convert_cell("  "))
        self.assertIs(csv_to_json.convert_cell("TRUE"), True)
        self.assertIs(csv_to_json.convert_cell("false"), False)
        self.assertEqual(csv_to_json.convert_cell("-42"), -42)
        self.assertEqual(csv_to_json.convert_cell("1.5e3"), 1500.0)
        self.assertEqual(csv_to_json.convert_cell("hola"), "hola")
        self.assertEqual(csv_to_json.convert_cell("nan"), "nan")
        self.assertEqual(csv_to_json.convert_cell("007"), "007")
        self.assertEqual(csv_to_json.convert_cell("1_000"), "1_000")
        self.assertEqual(csv_to_json.convert_cell("0"), 0)
        self.assertEqual(csv_to_json.convert_cell("0.5"), 0.5)

    def test_huge_number_stays_text_for_bignum(self):
        self.assertEqual(csv_to_json.convert_cell("2.5e1000"), "2.5e1000")


class BuildTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.src = Path(self.tmp.name) / "balance"
        self.out = Path(self.tmp.name) / "data"
        self.src.mkdir()

    def tearDown(self):
        self.tmp.cleanup()

    def write(self, name, text):
        (self.src / name).write_text(text, encoding="utf-8")

    def run_tool(self, *extra):
        return csv_to_json.main(["--src", str(self.src), "--out", str(self.out), *extra])

    def test_generates_rows_and_skips_blank_lines(self):
        self.write("enemies.csv", "﻿id,hp,boss\nslime,10,false\n,,\nscarecrow,2.5e1000,true\n")
        self.assertEqual(self.run_tool(), 0)
        data = json.loads((self.out / "enemies.json").read_text(encoding="utf-8"))
        self.assertEqual(data, [
            {"id": "slime", "hp": 10, "boss": False},
            {"id": "scarecrow", "hp": "2.5e1000", "boss": True},
        ])

    def test_short_rows_are_padded_with_null(self):
        self.write("t.csv", "a,b\n1\n")
        self.run_tool()
        data = json.loads((self.out / "t.json").read_text(encoding="utf-8"))
        self.assertEqual(data, [{"a": 1, "b": None}])

    def test_empty_csv_gives_empty_list(self):
        self.write("empty.csv", "")
        self.run_tool()
        self.assertEqual((self.out / "empty.json").read_text(encoding="utf-8"), "[]\n")

    def test_bad_headers_and_rows_fail(self):
        for text in ("a,,c\n", "a,a\n", "a\n1,2\n"):
            with self.subTest(text=text):
                self.write("bad.csv", text)
                self.assertEqual(self.run_tool(), 1)

    def test_missing_src_fails_without_deleting(self):
        self.write("t.csv", "a\n1\n")
        self.run_tool()
        code = csv_to_json.main(["--src", str(self.src / "nope"), "--out", str(self.out)])
        self.assertEqual(code, 1)
        self.assertTrue((self.out / "t.json").exists())

    def test_check_detects_stale_and_orphan_files(self):
        self.write("t.csv", "a\n1\n")
        self.assertEqual(self.run_tool("--check"), 1)  # aún no generado
        self.run_tool()
        self.assertEqual(self.run_tool("--check"), 0)
        self.write("t.csv", "a\n2\n")
        self.assertEqual(self.run_tool("--check"), 1)  # CSV cambiado
        self.run_tool()
        (self.out / "old.json").write_text("[]\n", encoding="utf-8")
        self.assertEqual(self.run_tool("--check"), 1)  # JSON huérfano
        self.run_tool()
        self.assertFalse((self.out / "old.json").exists())


if __name__ == "__main__":
    unittest.main()
