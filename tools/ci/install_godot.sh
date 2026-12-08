#!/usr/bin/env bash
# Instala Godot (versión fijada) en Linux para la CI, verificando el SHA512 oficial.
# Uso: tools/ci/install_godot.sh DESTINO [--web-templates]
# Deja DESTINO/godot y, con --web-templates, las plantillas web en la carpeta de Godot.
set -euo pipefail

VERSION="4.7.2"
BASE="https://github.com/godotengine/godot-builds/releases/download/${VERSION}-stable"
DEST="$1"
mkdir -p "$DEST"
cd "$DEST"

curl -fsSL -o SHA512-SUMS.txt "$BASE/SHA512-SUMS.txt"

fetch() {  # descarga y verifica un archivo de la release
    local name="$1"
    [ -f "$name" ] || curl -fsSL -o "$name" "$BASE/$name"
    grep " $name\$" SHA512-SUMS.txt | sha512sum -c - || { rm -f "$name"; exit 1; }
}

if [ ! -x godot ]; then
    fetch "Godot_v${VERSION}-stable_linux.x86_64.zip"
    unzip -q -o "Godot_v${VERSION}-stable_linux.x86_64.zip"
    mv "Godot_v${VERSION}-stable_linux.x86_64" godot
    rm "Godot_v${VERSION}-stable_linux.x86_64.zip"
fi

if [ "${2:-}" = "--web-templates" ]; then
    templates="$HOME/.local/share/godot/export_templates/${VERSION}.stable"
    mkdir -p "$templates"
    if [ ! -f web-templates/web_nothreads_release.zip ]; then
        fetch "Godot_v${VERSION}-stable_export_templates.tpz"
        # el .tpz es un zip de 1,3 GB: solo guardamos las plantillas web
        unzip -q -o "Godot_v${VERSION}-stable_export_templates.tpz" "templates/web*" "templates/version.txt"
        mkdir -p web-templates
        mv templates/* web-templates/
        rm -rf templates "Godot_v${VERSION}-stable_export_templates.tpz"
    fi
    cp web-templates/* "$templates/"
fi

./godot --version
