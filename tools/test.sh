#!/bin/sh
# Testgruppen ohne Bild. `sh tools/test.sh` = alle, jede Gruppe in eigenem Prozess (höchstens 4 zugleich).
cd "$(dirname "$0")/.."
# Lange Reihen zuerst, damit am Ende nicht eine allein nachläuft.
LONG="hunt diet world life works divine worlds"
G="$*"; [ -n "$G" ] || G="$LONG $(ls game/tests/suites/*.gd | xargs -n1 basename | sed 's/\.gd$//' | grep -vxE "$(echo $LONG | tr ' ' '|')")"
# Ein Skriptfehler bricht einen Test ab, ohne dass eine Prüfung fehlschlägt; deshalb zählt er hier als Fehler.
printf '%s\n' $G | xargs -P 4 -I{} sh -c '
	OUT=$(OMG_DATA="$(cygpath -m "${TMPDIR:-/tmp}")/omg_test_{}" timeout ${T:-180} sh tools/godot.sh --headless res://tests/runner.tscn -- suite={} ${ARGS} 2>&1 | grep -vE "^Godot Engine|^$|^\[kernel\]|WARNING: [0-9]+ RID|at: (finalize|cleanup)" | cut -c1-260 | head -${N:-60})
	case "$OUT" in *"] {}: "*) ;; *) OUT=$(printf "%s\n[FEHLER] {}: kein Ergebnis, nach ${T:-180} s abgebrochen oder abgestürzt" "$OUT");; esac
	case "$OUT" in *"SCRIPT ERROR"*) OUT=$(printf "%s\n" "$OUT" | sed "s/^\[ok\] /[FEHLER, Skriptfehler] /");; esac
	printf "%s\n" "$OUT"'
