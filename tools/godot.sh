#!/bin/sh
# Godot mit eigenem Datenordner, damit Prüfungen nie echte Spielstände berühren.
W="$(cd "$(dirname "$0")/.." && { pwd -W 2>/dev/null || pwd; })"
export OMG_DATA="${OMG_DATA:-$(cygpath -m "${TMPDIR:-/tmp}")/omg_werkstatt}"
exec "${GODOT:-/f/Projects/_engine/Godot_v4.8-stable_win64_console.exe}" --path "$W/game" "$@"
