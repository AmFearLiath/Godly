#!/bin/sh
# Alle Skripte auf Schreibfehler prüfen: sh tools/pruefen.sh
cd "$(dirname "$0")/.."
timeout 60 sh tools/godot.sh --headless res://tools/pruefen.tscn 2>&1 | grep -aE "Parse Error|Compile Error|reload \(|FEHLER|fehlerhaft" | sort -u | head -${N:-60}
