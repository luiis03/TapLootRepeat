#!/usr/bin/env bash
# Lanzador de hooks de Skörd. Busca un Python 3.9+ que funcione (en Windows,
# "python3" puede ser el alias vacío de la Microsoft Store) y ejecuta hooks.py.
# Si no hay Python, no bloquea nada: avisa y sale con 0.
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
for py in python3 python py; do
    if command -v "$py" >/dev/null 2>&1 \
        && "$py" -c "import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)" >/dev/null 2>&1; then
        exec "$py" "$here/hooks.py" "$@"
    fi
done
echo "skord-hooks: no se encontró Python 3.9+; hooks desactivados (ver docs/SETUP-PC.md)" >&2
exit 0
