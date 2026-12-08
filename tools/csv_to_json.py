"""Convierte las tablas de equilibrio balance/*.csv en data/*.json.

Cada CSV (UTF-8, separado por comas, con cabecera) se convierte en una lista de objetos,
uno por fila. Las celdas se tipan solas:
  vacía -> null, true/false -> booleano, entero -> int, decimal -> float.
  Un número fuera del rango de float (p. ej. 2.5e1000) se queda como texto: el juego lo lee
  con BigNum.from_string(). Lo demás es texto.

Uso:
  python tools/csv_to_json.py            # regenera data/
  python tools/csv_to_json.py --check    # CI: falla si data/ no coincide con balance/
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
INT_RE = re.compile(r"^[+-]?\d+$")
# Códigos con ceros a la izquierda ("007") siguen siendo texto, no el número 7.
LEADING_ZERO_RE = re.compile(r"^[+-]?0\d")


def convert_cell(text: str):
    value = text.strip()
    if value == "":
        return None
    if value.lower() in ("true", "false"):
        return value.lower() == "true"
    if LEADING_ZERO_RE.match(value) or "_" in value:  # float() aceptaría "1_000"
        return value
    if INT_RE.match(value):
        return int(value)
    try:
        number = float(value)
    except ValueError:
        return value
    if math.isnan(number):
        return value
    return value if math.isinf(number) else number


def read_table(csv_path: Path) -> list[dict]:
    with csv_path.open(encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.reader(handle))
    if not rows:
        return []
    header = [name.strip() for name in rows[0]]
    if any(not name for name in header):
        raise ValueError(f"{csv_path.name}: hay una columna sin nombre en la cabecera")
    if len(set(header)) != len(header):
        raise ValueError(f"{csv_path.name}: hay columnas repetidas en la cabecera")
    table = []
    for line_no, row in enumerate(rows[1:], start=2):
        if not any(cell.strip() for cell in row):
            continue  # filas vacías al final de la hoja
        if len(row) > len(header):
            raise ValueError(f"{csv_path.name}:{line_no}: más celdas que columnas")
        row = row + [""] * (len(header) - len(row))
        table.append({name: convert_cell(cell) for name, cell in zip(header, row)})
    return table


def render(table: list[dict]) -> str:
    return json.dumps(table, indent=2, ensure_ascii=False) + "\n"


def build(src: Path) -> dict[str, str]:
    """Nombre del JSON -> contenido, para cada CSV de src."""
    return {f"{p.stem}.json": render(read_table(p)) for p in sorted(src.glob("*.csv"))}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--src", type=Path, default=ROOT / "balance")
    parser.add_argument("--out", type=Path, default=ROOT / "data")
    parser.add_argument("--check", action="store_true", help="no escribe; falla si hay diferencias")
    args = parser.parse_args(argv)
    if not args.src.is_dir():  # si no, se borrarían todos los JSON como "huérfanos"
        print(f"ERROR: no existe la carpeta de origen {args.src}", file=sys.stderr)
        return 1

    try:
        expected = build(args.src)
    except ValueError as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1
    existing = {p.name for p in args.out.glob("*.json")} if args.out.is_dir() else set()

    if args.check:
        problems = [f"desactualizado: {name}" for name, text in expected.items()
                    if not (args.out / name).is_file()
                    or (args.out / name).read_text(encoding="utf-8") != text]
        problems += [f"sin CSV de origen: {name}" for name in sorted(existing - expected.keys())]
        for problem in problems:
            print(f"ERROR: data/{problem}. Ejecuta: python tools/csv_to_json.py", file=sys.stderr)
        if not problems:
            print(f"OK: {len(expected)} tablas al día")
        return 1 if problems else 0

    args.out.mkdir(parents=True, exist_ok=True)
    for name, text in expected.items():
        (args.out / name).write_text(text, encoding="utf-8", newline="\n")
    for name in existing - expected.keys():
        (args.out / name).unlink()  # su CSV ya no existe
    print(f"OK: {len(expected)} tablas escritas en {args.out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
