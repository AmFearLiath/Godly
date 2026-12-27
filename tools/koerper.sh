#!/bin/sh
# Körper neu berechnen und nach Godot übernehmen: sh tools/koerper.sh hand [kreatur ...]
cd "$(dirname "$0")/.." && for n in "$@"; do python "art/$n.py" & done; wait
sh tools/godot.sh --headless res://tools/mesh_import.tscn -- in="$(pwd -W 2>/dev/null || pwd)/art/out" only="$(echo "$*" | tr ' ' ',')" 2>&1 | grep -E "bodies|ERROR|Fehler"
