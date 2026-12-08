import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import check_coverage  # noqa: E402

SAMPLE = '''class_name Foo
extends RefCounted
## Doc.

const A := 1
var b: int = 2


func f(x: int) -> int:
	# comentario
	var total := 0
	if x > 0:
		total = call_long(
			x,
			2)
	elif x < 0:
		total = -1
	else:
		pass
	match x:
		1:
			total += 1
		_:
			total += 2
	var text := """varias
líneas"""
	return total


static func g() -> void: pass


class Inner:
	var c := 3

	func h() -> void:
		print("a(")
'''


class ExecutableLinesTest(unittest.TestCase):
    def test_sample(self):
        lines = check_coverage.executable_lines(SAMPLE)
        self.assertEqual(lines, [11, 12, 13, 17, 19, 20, 22, 24, 25, 27, 37])

    def test_instrument_keeps_indent_and_order(self):
        src = "func f():\n\tvar a := 1\n\treturn a\n"
        out = check_coverage.instrument(src, {2: 0, 3: 1})
        self.assertEqual(out, "func f():\n\tSkordCoverage.hit(0)\n\tvar a := 1\n"
                              "\tSkordCoverage.hit(1)\n\treturn a\n")

    def test_backslash_continuation_is_skipped(self):
        src = "func f():\n\tvar a := 1 + \\\n\t\t2\n\treturn a\n"
        self.assertEqual(check_coverage.executable_lines(src), [2, 4])


if __name__ == "__main__":
    unittest.main()
