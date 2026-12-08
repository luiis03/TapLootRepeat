"""Hooks de Claude Code para Skörd.

Subcomandos (los llama .claude/settings.json a través de run.sh):
  session-start  SessionStart: comprueba herramientas e informa de versiones.
  protect        PreToolUse (Edit/Write): bloquea editar a mano datos generados y addons.
  format         PostToolUse (Edit/Write): gdformat + gdlint sobre el .gd editado.
  stop-checks    Stop: si cambió código .gd, ejecuta tests GUT y control de cobertura.

Basado en los hooks de godot-superpowers (MIT, (c) 2026 godot-superpowers
contributors), reescrito en Python para funcionar igual en Windows y Linux.
Ver docs/THIRD_PARTY.md.

Códigos de salida (convención de Claude Code):
  0 = todo bien / no aplica.
  2 = bloquear (PreToolUse) o devolver el mensaje de stderr a Claude.
"""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
from pathlib import Path

PROJECT_DIR = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2])
GODOT_VERSION = "4.7.2"  # versión fijada; cambiarla solo en una PR dedicada
GUT_RUNNER = "addons/gut/gut_cmdln.gd"
COVERAGE_SCRIPT = "tools/check_coverage.py"
TEST_TIMEOUT_S = 600

# Rutas que nunca se editan a mano (relativas al proyecto, con "/" como separador).
PROTECTED = [
    ("data/", ".json", "Se genera desde balance/*.csv con tools/csv_to_json.py. Edita el CSV."),
    ("addons/", "", "Addon de terceros: no se modifica. Actualízalo con una PR dedicada."),
]


def read_payload() -> dict:
    raw = sys.stdin.buffer.read() if not sys.stdin.isatty() else b""
    if not raw:
        return {}
    try:
        return json.loads(raw.decode("utf-8", errors="replace"))
    except json.JSONDecodeError:
        return {}


def rel_path(path_str: str) -> str | None:
    """Ruta relativa al proyecto con "/" o None si está fuera."""
    if not path_str:
        return None
    p = Path(path_str)
    if not p.is_absolute():
        p = PROJECT_DIR / p
    try:
        return p.resolve().relative_to(PROJECT_DIR.resolve()).as_posix()
    except ValueError:
        return None


def edited_paths(payload: dict) -> list[str]:
    tool_input = payload.get("tool_input") or {}
    paths = [tool_input.get("file_path") or tool_input.get("path") or ""]
    for edit in tool_input.get("edits") or []:  # por si alguna herramienta lista varios
        if isinstance(edit, dict) and edit.get("file_path"):
            paths.append(edit["file_path"])
    return [p for p in paths if p]


LOCAL_STATE = PROJECT_DIR / ".claude" / "skord.local.json"  # lo escribe tools/setup/setup-windows.ps1


def local_state() -> dict:
    try:
        return json.loads(LOCAL_STATE.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return {}


def find_godot() -> str | None:
    candidates = [os.environ.get("GODOT"), local_state().get("godot")]
    if os.environ.get("LOCALAPPDATA"):
        candidates.append(str(Path(os.environ["LOCALAPPDATA"]) / "Skord" / "Godot" / GODOT_VERSION
                              / f"Godot_v{GODOT_VERSION}-stable_win64_console.exe"))
    for cand in candidates:
        if cand and (Path(cand).is_file() or shutil.which(cand)):
            return cand
    for name in ("godot", "godot4", "Godot", "godot.exe"):
        found = shutil.which(name)
        if found:
            return found
    return None


def gdtool(tool: str) -> list[str] | None:
    """Comando para gdformat/gdlint: primero como módulo del Python actual (no depende del PATH)."""
    module = {"gdformat": "gdtoolkit.formatter", "gdlint": "gdtoolkit.linter"}[tool]
    try:
        import importlib.util
        if importlib.util.find_spec(module):
            return [sys.executable, "-m", module]
    except ImportError:
        pass
    found = shutil.which(tool)
    return [found] if found else None


def run(cmd: list[str], timeout: int = 120) -> subprocess.CompletedProcess:
    return subprocess.run(
        cmd, cwd=PROJECT_DIR, capture_output=True, text=True,
        encoding="utf-8", errors="replace", timeout=timeout,
    )


def tail(text: str, lines: int = 40) -> str:
    return "\n".join(text.strip().splitlines()[-lines:])


# --------------------------------------------------------------------------- hooks

def cmd_session_start(_: dict) -> int:
    notes, missing = [], []
    godot = find_godot()
    if godot:
        try:
            version = run([godot, "--version"], timeout=30).stdout.strip().splitlines()[0]
        except Exception:  # noqa: BLE001 - solo informativo
            version = "?"
        notes.append(f"godot: {version}")
        if not version.startswith(GODOT_VERSION):
            notes.append(f"AVISO: el proyecto fija Godot {GODOT_VERSION}.")
            missing.append(f"Godot {GODOT_VERSION}")
    else:
        missing.append(f"Godot {GODOT_VERSION}")

    if not gdtool("gdformat"):
        if os.environ.get("CLAUDE_CODE_REMOTE") == "true":
            res = subprocess.run([sys.executable, "-m", "pip", "install", "-q", "gdtoolkit==4.*"],
                                 capture_output=True, text=True)
            notes.append("gdtoolkit instalado." if res.returncode == 0
                         else "AVISO: no se pudo instalar gdtoolkit.")
        else:
            missing.append("gdtoolkit")
    else:
        notes.append("gdtoolkit: ok")

    state = local_state()
    if os.name == "nt" and not state.get("complete"):
        missing.append("estado de configuración (.claude/skord.local.json)")
    pending_user = [k for k, v in (state.get("user_steps") or {}).items() if not v]

    if not (PROJECT_DIR / "project.godot").exists():
        notes.append("Aún no existe project.godot (se crea en el hito 0).")

    if missing and os.environ.get("CLAUDE_CODE_REMOTE") != "true":
        print("ENTORNO SIN CONFIGURAR. Falta: " + ", ".join(missing) + ".\n"
              "Antes de cualquier otra tarea, lee y ejecuta docs/BOOTSTRAP.md "
              "(hazlo tú; no le pidas al autor que siga una guía).")
    elif pending_user:
        print("Configuración casi lista. Pasos del autor pendientes: " + ", ".join(pending_user)
              + ". Recuérdaselos brevemente (ver docs/BOOTSTRAP.md, paso 4).")
    print("Skörd — estado del entorno:\n- " + "\n- ".join(notes or ["(sin datos)"]))
    return 0


def cmd_protect(payload: dict) -> int:
    for path in edited_paths(payload):
        rel = rel_path(path)
        if rel is None:
            continue
        for prefix, suffix, reason in PROTECTED:
            if rel.startswith(prefix) and rel.endswith(suffix):
                print(f"Bloqueado: '{rel}' no se edita a mano. {reason}", file=sys.stderr)
                return 2
    return 0


def cmd_format(payload: dict) -> int:
    gd_files = []
    for path in edited_paths(payload):
        rel = rel_path(path)
        if rel and rel.endswith(".gd") and not rel.startswith("addons/") \
                and (PROJECT_DIR / rel).is_file():
            gd_files.append(rel)
    fmt, lint_cmd = gdtool("gdformat"), gdtool("gdlint")
    if not gd_files or not fmt:
        return 0
    run([*fmt, *gd_files])
    if lint_cmd:
        lint = run([*lint_cmd, *gd_files])
        if lint.returncode != 0:
            print("gdlint encontró problemas; corrígelos:\n"
                  + tail(lint.stdout + lint.stderr), file=sys.stderr)
            return 2
    return 0


def changed_gd_files() -> list[str]:
    try:
        out = run(["git", "status", "--porcelain", "--untracked-files=all"], timeout=30).stdout
    except Exception:  # noqa: BLE001
        return []
    files = []
    for line in out.splitlines():
        name = line[3:].split(" -> ")[-1].strip().strip('"')
        if name.endswith(".gd") and not name.startswith("addons/"):
            files.append(name)
    return files


def cmd_stop_checks(payload: dict) -> int:
    if payload.get("stop_hook_active"):
        return 0  # ya se avisó en esta parada: no entrar en bucle
    if not changed_gd_files():
        return 0
    godot = find_godot()
    if not godot or not (PROJECT_DIR / "project.godot").exists() \
            or not (PROJECT_DIR / GUT_RUNNER).exists():
        return 0  # session-start ya avisa de lo que falta

    problems = []
    try:
        # tools/run_tests.py: GUT ignora en silencio los tests que no compilan
        tests = run([sys.executable, "tools/run_tests.py", "--godot", godot],
                    timeout=TEST_TIMEOUT_S)
        if tests.returncode != 0:
            problems.append("Tests GUT fallando:\n" + tail(tests.stdout + tests.stderr))
    except subprocess.TimeoutExpired:
        problems.append(f"Los tests superaron {TEST_TIMEOUT_S}s.")

    if (PROJECT_DIR / COVERAGE_SCRIPT).exists():
        cov = run([sys.executable, COVERAGE_SCRIPT, "--min", "80"], timeout=TEST_TIMEOUT_S)
        if cov.returncode != 0:
            problems.append("Cobertura por debajo del 80 %:\n" + tail(cov.stdout + cov.stderr))

    if problems:
        print("\n\n".join(problems) + "\n\nArréglalo antes de terminar.", file=sys.stderr)
        return 2
    return 0


COMMANDS = {
    "session-start": cmd_session_start,
    "protect": cmd_protect,
    "format": cmd_format,
    "stop-checks": cmd_stop_checks,
}


def main() -> int:
    if len(sys.argv) != 2 or sys.argv[1] not in COMMANDS:
        print(f"uso: hooks.py {{{'|'.join(COMMANDS)}}}", file=sys.stderr)
        return 0
    try:
        return COMMANDS[sys.argv[1]](read_payload())
    except Exception as exc:  # noqa: BLE001 - un hook roto nunca debe bloquear el trabajo
        print(f"skord-hooks ({sys.argv[1]}): error interno ignorado: {exc}", file=sys.stderr)
        return 0


if __name__ == "__main__":
    sys.exit(main())
