#!/bin/sh
# Testgruppen ohne Bild. `sh tools/test.sh` = alle, jede Gruppe in eigenem Prozess (höchstens 4 zugleich).
cd "$(dirname "$0")/.."
G="$*"; [ -n "$G" ] || G=$(ls game/tests/suites/*.gd | xargs -n1 basename | sed 's/\.gd$//')
printf '%s\n' $G | xargs -P 4 -I{} sh -c 'OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_test_{}" timeout ${T:-110} sh tools/godot.sh --headless res://tests/runner.tscn -- suite={} ${ARGS} 2>&1 | grep -vE "^Godot Engine|^$|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" | cut -c1-260 | head -${N:-60}'
