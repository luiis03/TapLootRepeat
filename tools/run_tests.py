"""Ejecuta los tests GUT y falla también si algún script no compila.

GUT se salta en silencio un archivo de tests con errores de sintaxis y termina con código 0,
así que un test roto parecería aprobado. Este envoltorio lo detecta en la salida.

Uso: python tools/run_tests.py [--godot RUTA] [--path PROYECTO] [opciones extra de GUT]
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ERROR_MARKERS = ("SCRIPT ERROR:", "Parse Error:", "Failed to load script")


def script_errors(output: str) -> list[str]:
    return [line.strip() for line in output.splitlines()
            if any(marker in line for marker in ERROR_MARKERS)]


def run(godot: str, project: Path, extra: list[str], timeout: int = 600) -> tuple[int, str]:
    """Devuelve (código, salida). Código distinto de 0 si fallan tests o hay scripts rotos."""
    subprocess.run([godot, "--headless", "--path", str(project), "--import"],
                   capture_output=True, timeout=timeout)
    result = subprocess.run(
        [godot, "--headless", "--path", str(project), "-s", "addons/gut/gut_cmdln.gd", "-gexit",
         *extra],
        capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=timeout)
    output = result.stderr + result.stdout  # el resumen de GUT (stdout) queda al final
    errors = script_errors(output)
    if errors:
        output += "\nERROR: hay scripts que no compilan (GUT los ignora):\n" + "\n".join(errors)
        return 1, output
    return result.returncode, output


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Tests GUT que fallan con scripts rotos")
    parser.add_argument("--godot", default=None)
    parser.add_argument("--path", type=Path, default=ROOT)
    args, extra = parser.parse_known_args(argv)
    sys.path.insert(0, str(Path(__file__).parent))
    from check_coverage import find_godot  # misma búsqueda de Godot que la cobertura

    godot = find_godot(args.godot)
    if not godot:
        print("ERROR: no encuentro Godot (define GODOT o usa --godot).", file=sys.stderr)
        return 1
    code, output = run(godot, args.path, extra)
    print(output[-6000:])
    return code


if __name__ == "__main__":
    sys.exit(main())
