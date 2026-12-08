"""Cobertura de líneas para GDScript (src/core y src/services) con GUT.

GDScript no tiene una herramienta de cobertura madura y no queremos más addons, así que:
  1. Copia el proyecto a una carpeta temporal.
  2. En la copia, antes de cada línea ejecutable de los .gd medidos, inserta
     `SkordCoverage.hit(N)` con la misma sangría.
  3. Ejecuta GUT en la copia; un hook posterior guarda las líneas alcanzadas.
  4. Informa del porcentaje por archivo y total, y falla si el total baja de --min.

Línea ejecutable = sentencia dentro de una función. No cuentan las declaraciones
(func, var/const de clase, class_name…), ni `else`/`elif`, ni los patrones de `match`, ni las
líneas de continuación de una expresión partida en varias líneas.

Uso: python tools/check_coverage.py [--min 80] [--godot RUTA]
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MEASURED_DIRS = ("src/core", "src/services")
HELPER_DIR = "__coverage"
FUNC_RE = re.compile(r"^(static\s+)?func\b")
NOT_STATEMENTS = ("elif ", "elif(", "else:", "else :", "@")

HELPER_GD = """class_name SkordCoverage
extends RefCounted

static var hits := {}


static func hit(id: int) -> void:
\thits[id] = true
"""

POST_RUN_GD = """extends GutHookScript


func run() -> void:
\tvar file := FileAccess.open("res://__coverage/hits.json", FileAccess.WRITE)
\tfile.store_string(JSON.stringify(SkordCoverage.hits.keys()))
"""


def _scan(code: str, depth: int, in_string: str | None) -> tuple[int, str | None]:
    """Recorre una línea y devuelve (profundidad de paréntesis, cadena triple abierta)."""
    i = 0
    while i < len(code):
        if in_string:
            if code.startswith(in_string, i):
                i += len(in_string)
                in_string = None
                continue
            if code[i] == "\\":
                i += 1
            i += 1
            continue
        ch = code[i]
        if ch == "#":
            break
        if code.startswith('"""', i) or code.startswith("'''", i):
            in_string = code[i:i + 3]
            i += 3
            continue
        if ch in "\"'":
            end = i + 1
            while end < len(code) and code[end] != ch:
                end += 2 if code[end] == "\\" else 1
            i = end + 1
            continue
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth = max(0, depth - 1)
        i += 1
    return depth, in_string


def executable_lines(source: str) -> list[int]:
    """Números de línea (desde 1) que se instrumentan y cuentan para la cobertura."""
    result = []
    depth, in_string, continued = 0, None, False
    func_indent = None
    match_indents: list[int] = []  # sangría de los patrones de cada `match` abierto
    pending_match = None  # sangría de un `match` cuyo primer patrón aún no hemos visto
    for number, line in enumerate(source.splitlines(), start=1):
        stripped = line.strip()
        starts_inside = depth > 0 or in_string is not None or continued
        depth, in_string = _scan(line, depth, in_string)
        continued = stripped.endswith("\\") and not stripped.startswith("#")
        if starts_inside or not stripped or stripped.startswith("#"):
            continue
        indent = len(line) - len(line.lstrip())
        if func_indent is not None and indent <= func_indent:
            func_indent = None
        match_indents = [m for m in match_indents if m <= indent]
        if pending_match is not None:
            if indent > pending_match:
                match_indents.append(indent)
            pending_match = None
        if FUNC_RE.match(stripped):
            func_indent = indent
            continue
        if func_indent is None or indent in match_indents or stripped.startswith(NOT_STATEMENTS):
            continue
        result.append(number)
        if stripped.startswith("match ") and stripped.endswith(":"):
            pending_match = indent
    return result


def instrument(source: str, ids: dict[int, int]) -> str:
    """Inserta SkordCoverage.hit(id) antes de cada línea de [ids] (línea -> id)."""
    out = []
    for number, line in enumerate(source.splitlines(), start=1):
        if number in ids:
            indent = line[:len(line) - len(line.lstrip())]
            out.append(f"{indent}SkordCoverage.hit({ids[number]})")
        out.append(line)
    return "\n".join(out) + "\n"


def find_godot(explicit: str | None) -> str | None:
    candidates = [explicit, os.environ.get("GODOT")]
    state = ROOT / ".claude" / "skord.local.json"
    if state.is_file():
        try:
            candidates.append(json.loads(state.read_text(encoding="utf-8-sig")).get("godot"))
        except ValueError:
            pass
    for cand in candidates:
        if cand and (Path(cand).is_file() or shutil.which(cand)):
            return cand
    return shutil.which("godot") or shutil.which("godot4")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Cobertura de GDScript con GUT")
    parser.add_argument("--min", type=float, default=80.0, help="porcentaje mínimo total")
    parser.add_argument("--godot", help="ejecutable de Godot (por defecto: $GODOT)")
    args = parser.parse_args(argv)

    godot = find_godot(args.godot)
    if not godot:
        print("ERROR: no encuentro Godot (define GODOT o usa --godot).", file=sys.stderr)
        return 1

    with tempfile.TemporaryDirectory(prefix="skord-cov-") as tmp:
        work = Path(tmp) / "project"
        # art/ puede pesar cientos de MB (art/incoming); Godot no carga art, docs ni .claude
        skip = shutil.ignore_patterns(".git", "build", "export", "art", "docs", ".claude")
        shutil.copytree(ROOT, work, ignore=skip)
        lines_by_id: dict[int, tuple[str, int]] = {}
        totals: dict[str, int] = {}
        for folder in MEASURED_DIRS:
            for path in sorted((work / folder).rglob("*.gd")):
                rel = path.relative_to(work).as_posix()
                source = path.read_text(encoding="utf-8")
                ids = {}
                for number in executable_lines(source):
                    ids[number] = len(lines_by_id)
                    lines_by_id[ids[number]] = (rel, number)
                totals[rel] = len(ids)
                path.write_text(instrument(source, ids), encoding="utf-8", newline="\n")
        if not lines_by_id:
            print("OK: no hay código que medir en " + ", ".join(MEASURED_DIRS))
            return 0

        helper = work / HELPER_DIR
        helper.mkdir()
        (helper / "skord_coverage.gd").write_text(HELPER_GD, encoding="utf-8", newline="\n")
        (helper / "post_run.gd").write_text(POST_RUN_GD, encoding="utf-8", newline="\n")
        common = [godot, "--headless", "--path", str(work)]
        subprocess.run([*common, "--import"], capture_output=True, timeout=600)
        run = subprocess.run(
            [*common, "-s", "addons/gut/gut_cmdln.gd", "-gexit",
             f"-gpost_run_script=res://{HELPER_DIR}/post_run.gd"],
            capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600)
        hits_file = helper / "hits.json"
        if run.returncode != 0 or not hits_file.is_file():
            print((run.stdout + run.stderr)[-4000:])
            print("ERROR: GUT terminó con error (salida arriba); sin tests en verde no hay "
                  "cobertura.", file=sys.stderr)
            return 1
        hit_ids = {int(i) for i in json.loads(hits_file.read_text(encoding="utf-8"))}

    missed: dict[str, list[int]] = {rel: [] for rel in totals}
    for line_id, (rel, number) in lines_by_id.items():
        if line_id not in hit_ids:
            missed[rel].append(number)
    print(f"{'archivo':<50} {'líneas':>7} {'cubierto':>9}  sin cubrir")
    for rel, total in totals.items():
        pct = 100.0 * (total - len(missed[rel])) / total if total else 100.0
        lines = ",".join(map(str, missed[rel][:15])) + ("…" if len(missed[rel]) > 15 else "")
        print(f"{rel:<50} {total:>7} {pct:>8.1f}%  {lines}")
    covered = len(lines_by_id) - sum(map(len, missed.values()))
    pct = 100.0 * covered / len(lines_by_id)
    print(f"TOTAL: {pct:.1f}% ({covered}/{len(lines_by_id)} líneas), mínimo {args.min:.0f}%")
    return 0 if pct >= args.min else 1


if __name__ == "__main__":
    sys.exit(main())
