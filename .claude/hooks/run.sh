#!/usr/bin/env bash
# Lanzador de hooks de Skörd. Usa el Python que dejó tools/setup/setup-windows.ps1
# (.claude/skord.python) o, si no existe, busca un Python 3.9+ que funcione (en
# Windows, "python3" puede ser el alias vacío de la Microsoft Store).
# Sin Python no bloquea nada: avisa a Claude para que ejecute docs/BOOTSTRAP.md.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ok() { "$@" -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" >/dev/null 2>&1; }
if [ -f "$here/../skord.python" ]; then
    saved="$(tr -d '\r\n' < "$here/../skord.python")"
    if [ -n "$saved" ] && ok "$saved"; then exec "$saved" "$here/hooks.py" "$@"; fi
fi
for py in python3 python py; do
    if command -v "$py" >/dev/null 2>&1 && ok "$py"; then
        exec "$py" "$here/hooks.py" "$@"
    fi
done
if [ "$1" = "session-start" ]; then
    echo "ENTORNO SIN CONFIGURAR (no hay Python 3.9+). Antes de cualquier otra tarea, lee y ejecuta docs/BOOTSTRAP.md."
fi
exit 0
