#!/bin/sh
# Bewohnerfiguren neu bauen: sh tools/bewohner.sh <Ordner mit Figurenteilen> <human.res>
cd "$(dirname "$0")/.." && W="$(pwd -W 2>/dev/null || pwd)"
for f in man woman child; do "${BLENDER:-/f/_blender/blender.exe}" -b --factory-startup --python-exit-code 1 -P art/crowd.py -- "$1" $f 2>&1 | grep -E "Dreiecke|Error" & done; wait
sh tools/godot.sh --headless -s res://tools/crowd_bake.gd -- "$W/art/out" "$2" 2>&1 | grep -vE "^Godot|^$"
