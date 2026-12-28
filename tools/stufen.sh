#!/bin/sh
# Zwischenstufen der Bauteile vorrechnen. Braucht ein Fenster, weil ohne Grafik keine Netze geladen werden.
cd "$(dirname "$0")/.."
export OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_stufen"
timeout 100 sh tools/godot.sh --resolution 320x200 --audio-driver Dummy res://tools/stufen.tscn 2>&1 | grep -aE "Netze|SCRIPT|Parse"
rm -rf "$OMG_DATA"
