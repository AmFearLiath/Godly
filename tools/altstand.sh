#!/bin/sh
# Prüft mit einer Kopie, ob ein älterer Spielstand noch lädt: sh tools/altstand.sh <datei.omg>
cd "$(dirname "$0")/.."
export OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_altstand"
mkdir -p "$OMG_DATA/saves" && cp "$1" "$OMG_DATA/saves/auto.omg"
timeout ${T:-40} sh tools/godot.sh --headless res://tools/altstand.tscn 2>&1 | grep -vE "^Godot Engine|^$|^\[kernel\]|RID|Unreferenced|unref|Thread|Allocator|wait_to_finish|at: (finalize|cleanup)" | cut -c1-220
rm -rf "$OMG_DATA"
