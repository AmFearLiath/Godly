#!/bin/sh
# Leistungsmessung in 1080p (R=1920x1080). Währenddessen sollte sonst nichts rechnen.
cd "$(dirname "$0")/.."
export OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_leistung"
timeout ${T:-75} sh tools/godot.sh --resolution ${R:-1920x1080} --audio-driver Dummy res://tools/leistung.tscn -- "$@" 2>&1 | grep -aE "^\||Auflösung|ERROR|Error" | cut -c1-200
rm -rf "$OMG_DATA"
