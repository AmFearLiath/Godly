#!/bin/sh
# Bild aus dem Spiel: sh tools/bild.sh <szene> <name> [wert=...]; landet in proben/<name>.png. Nur das Spielbild, nie der Bildschirm.
cd "$(dirname "$0")/.." && mkdir -p proben && S="$1" && N="$2" && shift 2
W="$(pwd -W 2>/dev/null || pwd)"
rm -f "proben/$N.png"   # ein gescheiterter Lauf soll kein altes Bild zurücklassen
export OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_bild_$N"
timeout ${T:-60} sh tools/godot.sh --resolution ${R:-1100x700} --audio-driver Dummy "res://tools/$S.tscn" -- out="$W/proben/$N.png" "$@" 2>&1 | grep -vE "^Godot Engine|^$|^Vulkan|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" | cut -c1-260 | head -${L:-25}
