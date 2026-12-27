#!/bin/sh
# Körper neu berechnen und nach Godot übernehmen: sh tools/koerper.sh hand [kreatur ...]; die Kreatur bringt ihre langen Strähnen (kreatur_fell) mit
cd "$(dirname "$0")/.." && for n in "$@"; do python "art/$n.py" & done; wait
sh tools/godot.sh --headless res://tools/mesh_import.tscn -- in="$(pwd -W 2>/dev/null || pwd)/art/out" only="$(echo "$*" | tr ' ' ',' | sed 's/kreatur/kreatur,kreatur_fell/')" 2>&1 | grep -E "bodies|ERROR|Fehler"
